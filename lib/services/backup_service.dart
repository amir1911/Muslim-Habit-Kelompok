import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/utils/firebase_guard.dart';

/// Metadata ringkasan backup di Cloud Firestore
class BackupMetadataInfo {
  final bool exists;
  final DateTime? lastBackupAt;
  final int totalKeys;
  final int approxBytes;
  final List<String> categories;
  final int schemaVersion;
  final String? displayName;
  final String? email;

  const BackupMetadataInfo({
    required this.exists,
    this.lastBackupAt,
    this.totalKeys = 0,
    this.approxBytes = 0,
    this.categories = const [],
    this.schemaVersion = 1,
    this.displayName,
    this.email,
  });

  factory BackupMetadataInfo.empty() => const BackupMetadataInfo(exists: false);
}

/// Hasil operasi Backup atau Restore
class BackupOperationResult {
  final bool success;
  final String message;
  final int categoriesSynced;
  final int keysProcessed;
  final int approxBytes;
  final bool queuedOffline;

  const BackupOperationResult({
    required this.success,
    required this.message,
    this.categoriesSynced = 0,
    this.keysProcessed = 0,
    this.approxBytes = 0,
    this.queuedOffline = false,
  });
}

/// Service terpadu untuk Backup & Restore Otomatis ke Firebase Cloud Firestore.
///
/// Struktur Firestore:
///   `users/{uid}/backups/{kategori}`
/// Kategori:
///   - `metadata` (ringkasan ukuran, waktu, daftar kategori)
///   - `habit` (poin, level, streak, lencana, custom habits, progres harian, rekam sholat)
///   - `quran` (bookmark, tilawah, last session, progress surah, reader settings, khatam, hafalan)
///   - `puasa` (rencana puasa, alarm puasa, riwayat puasa)
///   - `mascot` (kostum, aksesoris, poin persahabatan, booster, potion, AI companion terpilih)
///   - `dzikir_doa` (statistik dzikir, target, suara/getar, riwayat, doa favorit & terbaca)
///   - `preferences_other` (profil non-sensitif, pengaturan chatbot, kota sholat, notifikasi, komunitas lokal)
class BackupService extends ChangeNotifier with WidgetsBindingObserver {
  static final BackupService _instance = BackupService._internal();
  factory BackupService() => _instance;
  BackupService._internal();

  static const int currentSchemaVersion = 1;
  static const int _maxDocBytes = 850 * 1024; // Batas aman di bawah 1 MiB Firestore
  static const Duration _autoBackupDebounceDuration = Duration(seconds: 15);

  // Kunci metadata internal BackupService di SharedPreferences (tidak ikut di-backup)
  static const String _keyAutoBackupEnabled = 'backup_auto_enabled_v1';
  static const String _keyLastBackupAtIso = 'backup_last_sync_at_iso_v1';
  static const String _keyPendingSync = 'backup_pending_sync_v1';
  static const String _keyLastBackupBytes = 'backup_last_bytes_v1';
  static const String _keyLastBackupKeys = 'backup_last_keys_v1';
  static const String _keyHashPrefix = 'backup_cat_hash_v1_';

  static const List<String> backupCategories = [
    'habit',
    'quran',
    'puasa',
    'mascot',
    'dzikir_doa',
    'preferences_other',
  ];

  // Key sensitif / cache sementara yang TIDAK boleh dicadangkan
  static const Set<String> _excludedExactKeys = {
    'user_auth_password',
    'cached_prayer_schedule_v3',
    'cached_random_verse',
    'cached_random_hadith',
    'cached_qibla_info',
    'cached_all_surahs_list',
    'cached_all_doa_list',
    'cache_kalender_hari_ini_v1',
    'community_list_v1', // Data daftar komunitas statis/cache besar
  };

  static const List<String> _excludedPrefixes = [
    'cached_surah_detail_',
    'cache_jadwal_puasa_',
    'adzan_played_',
    'backup_',
  ];

  bool _isInitialized = false;
  bool _isBackingUp = false;
  bool _isRestoring = false;
  bool _autoBackupEnabled = true;
  bool _hasPendingSync = false;
  DateTime? _lastBackupAt;
  int _lastBackupBytes = 0;
  int _lastBackupKeys = 0;
  String? _lastError;
  Timer? _debounceTimer;

  // Callback untuk memuat ulang seluruh Provider setelah Restore
  final List<Future<void> Function()> _reloadCallbacks = [];

  bool get isBackingUp => _isBackingUp;
  bool get isRestoring => _isRestoring;
  bool get isBusy => _isBackingUp || _isRestoring;
  bool get autoBackupEnabled => _autoBackupEnabled;
  bool get hasPendingSync => _hasPendingSync;
  DateTime? get lastBackupAt => _lastBackupAt;
  int get lastBackupBytes => _lastBackupBytes;
  int get lastBackupKeys => _lastBackupKeys;
  String? get lastError => _lastError;
  String? get currentUid => FirebaseGuard.currentUser?.uid;
  String? get currentUserEmail => FirebaseGuard.currentUser?.email;
  bool get isLoggedIn => currentUid != null;

  /// Inisialisasi BackupService saat startup aplikasi
  Future<void> init() async {
    if (_isInitialized) return;
    _isInitialized = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      _autoBackupEnabled = prefs.getBool(_keyAutoBackupEnabled) ?? true;
      _hasPendingSync = prefs.getBool(_keyPendingSync) ?? false;
      _lastBackupBytes = prefs.getInt(_keyLastBackupBytes) ?? 0;
      _lastBackupKeys = prefs.getInt(_keyLastBackupKeys) ?? 0;
      final iso = prefs.getString(_keyLastBackupAtIso);
      if (iso != null && iso.isNotEmpty) {
        _lastBackupAt = DateTime.tryParse(iso);
      }

      WidgetsBinding.instance.addObserver(this);

      // Jika ada antrean offline tertunda dan user login, coba sinkronisasi di background
      if (_hasPendingSync && _autoBackupEnabled && isLoggedIn) {
        scheduleAutoBackup(immediate: false);
      }
    } catch (e) {
      debugPrint('[BackupService] Init error: $e');
    }
  }

  void registerReloadCallback(Future<void> Function() callback) {
    if (!_reloadCallbacks.contains(callback)) {
      _reloadCallbacks.add(callback);
    }
  }

  void unregisterReloadCallback(Future<void> Function() callback) {
    _reloadCallbacks.remove(callback);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      // Saat aplikasi masuk background, segera flush antrean jika ada perubahan tertunda
      if (_hasPendingSync && _autoBackupEnabled && isLoggedIn && !_isBackingUp) {
        _debounceTimer?.cancel();
        unawaited(backupNow(force: false, silent: true));
      }
    } else if (state == AppLifecycleState.resumed) {
      // Saat aplikasi kembali aktif dan masih ada antrean offline, jadwalkan retry
      if (_hasPendingSync && _autoBackupEnabled && isLoggedIn && !_isBackingUp) {
        scheduleAutoBackup(immediate: false);
      }
    }
  }

  Future<void> setAutoBackupEnabled(bool enabled) async {
    _autoBackupEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyAutoBackupEnabled, enabled);
    notifyListeners();
    if (enabled && _hasPendingSync && isLoggedIn) {
      scheduleAutoBackup(immediate: false);
    }
  }

  /// Dipanggil oleh Provider/Service saat data penting pengguna berubah.
  /// Menggunakan debounce agar hemat kuota Firebase Spark.
  void scheduleAutoBackup({bool immediate = false}) {
    if (!_autoBackupEnabled) return;
    _markPendingSync();

    if (!isLoggedIn) return;

    _debounceTimer?.cancel();
    if (immediate) {
      unawaited(backupNow(force: false, silent: true));
    } else {
      _debounceTimer = Timer(_autoBackupDebounceDuration, () {
        unawaited(backupNow(force: false, silent: true));
      });
    }
  }

  Future<void> _markPendingSync() async {
    if (_hasPendingSync) return;
    _hasPendingSync = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyPendingSync, true);
    } catch (_) {}
    notifyListeners();
  }

  /// Menentukan kategori backup untuk sebuah key SharedPreferences
  static String? categorizeKey(String key) {
    if (_excludedExactKeys.contains(key)) return null;
    for (final prefix in _excludedPrefixes) {
      if (key.startsWith(prefix)) return null;
    }

    // A. HABIT
    if (key == 'user_points' ||
        key == 'user_level' ||
        key == 'streak_count' ||
        key == 'last_active_date' ||
        key == 'active_streak_dates_v2' ||
        key == 'muslim_habit_streak_data_v2' ||
        key == 'unlocked_badges' ||
        key == 'muslim_habit_muted_habit_ids' ||
        key == 'muslim_habit_custom_habits_v1' ||
        key.startsWith('habits_data_') ||
        key.startsWith('completed_habits_') ||
        key.startsWith('muslim_habit_quran_read_date_') ||
        key.startsWith('prayer_done_record_')) {
      return 'habit';
    }

    // B. AL-QUR'AN
    if (key == 'quran_bookmarked_verses' ||
        key == 'tilawah_current_page' ||
        key == 'tilawah_current_juz' ||
        key == 'recent_reading_surah_num' ||
        key == 'recent_reading_surah_name' ||
        key == 'recent_reading_ayah_num' ||
        key == 'recent_reading_progress' ||
        key == 'recent_reading_date' ||
        key == 'muslim_habit_last_session_v1' ||
        key.startsWith('reading_progress_surah_') ||
        key.startsWith('reader_') ||
        key.startsWith('khatam_') ||
        key.startsWith('hapalan_')) {
      return 'quran';
    }

    // C. PUASA
    if (key == 'muslim_habit_fasting_plans' ||
        key == 'muslim_habit_fasting_alarm_config' ||
        key.startsWith('puasa_completed_')) {
      return 'puasa';
    }

    // D. MASKOT
    if (key.startsWith('nunu_') || key == 'selected_ai_assistant_id') {
      return 'mascot';
    }

    // E. DZIKIR & DOA
    if (key == 'dhikr_stats' ||
        key.startsWith('dzikir_') ||
        key == 'favorite_doa_ids' ||
        key == 'read_doa_ids_today' ||
        key == 'read_doa_date') {
      return 'dzikir_doa';
    }

    // F. PREFERENSI & LAINNYA
    if (key == 'user_display_name' ||
        key == 'user_email_address' ||
        key == 'user_phone_number' ||
        key == 'user_avatar_path' ||
        key == 'user_habit_reminders_enabled' ||
        key == 'chatbot_tone_preference' ||
        key.startsWith('companion_pref_') ||
        key == 'habit_focus_updated_at_iso' ||
        key == 'habit_selected_focus_id' ||
        key == 'saved_prayer_city' ||
        key.startsWith('prayer_alarm_config_') ||
        key.startsWith('adzan_') ||
        key.startsWith('prayer_pre_reminder') ||
        key == 'has_completed_onboarding' ||
        key == 'muslim_habit_notifications_v1' ||
        key == 'smart_notification_history_v1' ||
        key.startsWith('community_')) {
      return 'preferences_other';
    }

    return null;
  }

  /// Mengumpulkan seluruh data dari SharedPreferences yang dikelompokkan per kategori
  Future<Map<String, Map<String, dynamic>>> collectBackupPayloads() async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, Map<String, dynamic>> result = {
      for (final cat in backupCategories) cat: <String, dynamic>{},
    };

    final allKeys = prefs.getKeys();
    for (final key in allKeys) {
      final category = categorizeKey(key);
      if (category == null) continue;

      final raw = prefs.get(key);
      if (raw == null) continue;

      Map<String, dynamic>? typedEntry;
      if (raw is String) {
        typedEntry = {'t': 's', 'v': raw};
      } else if (raw is int) {
        typedEntry = {'t': 'i', 'v': raw};
      } else if (raw is double) {
        typedEntry = {'t': 'd', 'v': raw};
      } else if (raw is bool) {
        typedEntry = {'t': 'b', 'v': raw};
      } else if (raw is List<String>) {
        typedEntry = {'t': 'sl', 'v': raw};
      } else if (raw is List) {
        typedEntry = {'t': 'sl', 'v': raw.map((e) => e.toString()).toList()};
      }

      if (typedEntry != null) {
        result[category]![key] = typedEntry;
      }
    }

    return result;
  }

  /// Menentukan displayName yang aman dari Firebase Auth dengan fallback profil lokal
  static String resolveDisplayName({
    String? firebaseDisplayName,
    String? localDisplayName,
  }) {
    final fb = firebaseDisplayName?.trim();
    if (fb != null && fb.isNotEmpty) return fb;
    final local = localDisplayName?.trim();
    if (local != null && local.isNotEmpty) return local;
    return '';
  }

  /// Hash deterministik ringan untuk mendeteksi perubahan payload per kategori
  static String computePayloadHash(Map<String, dynamic> payload) {
    final sortedKeys = payload.keys.toList()..sort();
    final sortedMap = <String, dynamic>{
      for (final k in sortedKeys) k: payload[k],
    };
    final jsonStr = jsonEncode(sortedMap);
    // FNV-1a 64-bit hash
    int hash = 0xcbf29ce484222325;
    for (final unit in utf8.encode(jsonStr)) {
      hash ^= unit;
      hash = (hash * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF;
    }
    return '${jsonStr.length}_$hash';
  }

  /// Cek konektivitas jaringan sederhana sebelum memanggil Firestore
  Future<bool> hasInternetConnection() async {
    try {
      final result = await InternetAddress.lookup('firestore.googleapis.com')
          .timeout(const Duration(seconds: 4));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Jalankan backup sekarang ke `users/{uid}/backups/{kategori}`.
  /// Jika [force] false, hanya menulis kategori yang hash-nya berubah.
  Future<BackupOperationResult> backupNow({
    bool force = true,
    bool silent = false,
  }) async {
    final uid = currentUid;
    if (uid == null) {
      return const BackupOperationResult(
        success: false,
        message: 'Silakan login terlebih dahulu untuk mencadangkan data.',
      );
    }

    if (_isBackingUp) {
      return const BackupOperationResult(
        success: false,
        message: 'Proses backup sedang berjalan.',
      );
    }

    _isBackingUp = true;
    _lastError = null;
    if (!silent) notifyListeners();

    try {
      final online = await hasInternetConnection();
      if (!online) {
        await _markPendingSync();
        _isBackingUp = false;
        _lastError = 'Tidak ada koneksi internet. Perubahan masuk antrean sinkronisasi.';
        notifyListeners();
        return const BackupOperationResult(
          success: false,
          queuedOffline: true,
          message: 'Koneksi terputus. Data masuk antrean & akan dicadangkan saat online.',
        );
      }

      final prefs = await SharedPreferences.getInstance();
      final payloads = await collectBackupPayloads();
      final firestore = FirebaseFirestore.instance;
      final backupsRef = firestore.collection('users').doc(uid).collection('backups');

      final batch = firestore.batch();
      int changedCategories = 0;
      int totalKeys = 0;
      int totalBytes = 0;
      final List<String> activeCategories = [];
      final Map<String, String> newHashes = {};

      for (final category in backupCategories) {
        final catPayload = payloads[category] ?? {};
        totalKeys += catPayload.length;

        // Pastikan ukuran payload tidak melampaui batas aman 850 KB
        final encodedBytes = utf8.encode(jsonEncode(catPayload)).length;
        totalBytes += encodedBytes;
        if (encodedBytes > _maxDocBytes) {
          debugPrint('[BackupService] Peringatan: ukuran kategori $category = $encodedBytes bytes');
        }

        if (catPayload.isNotEmpty) {
          activeCategories.add(category);
        }

        final hash = computePayloadHash(catPayload);
        final prevHash = prefs.getString('$_keyHashPrefix$category');

        if (force || hash != prevHash) {
          changedCategories++;
          newHashes[category] = hash;
          batch.set(
            backupsRef.doc(category),
            {
              'schemaVersion': currentSchemaVersion,
              'category': category,
              'keysCount': catPayload.length,
              'approxBytes': encodedBytes,
              'clientUpdatedAtIso': DateTime.now().toIso8601String(),
              'updatedAt': FieldValue.serverTimestamp(),
              'payload': catPayload,
            },
          );
        }
      }

      if (changedCategories == 0 && !force) {
        _hasPendingSync = false;
        await prefs.setBool(_keyPendingSync, false);
        _isBackingUp = false;
        notifyListeners();
        return BackupOperationResult(
          success: true,
          categoriesSynced: 0,
          keysProcessed: totalKeys,
          approxBytes: totalBytes,
          message: 'Data sudah sinkron. Tidak ada perubahan baru.',
        );
      }

      final now = DateTime.now();
      final fbUser = FirebaseGuard.currentUser;
      final resolvedDisplayName = resolveDisplayName(
        firebaseDisplayName: fbUser?.displayName,
        localDisplayName: prefs.getString('user_display_name'),
      );
      final resolvedEmail = fbUser?.email?.trim() ?? '';

      batch.set(
        backupsRef.doc('metadata'),
        {
          'schemaVersion': currentSchemaVersion,
          'uid': uid,
          'displayName': resolvedDisplayName,
          'email': resolvedEmail,
          'categories': activeCategories,
          'totalKeys': totalKeys,
          'approxBytes': totalBytes,
          'clientUpdatedAtIso': now.toIso8601String(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      await batch.commit();

      // Simpan state lokal setelah batch sukses
      for (final entry in newHashes.entries) {
        await prefs.setString('$_keyHashPrefix${entry.key}', entry.value);
      }
      _lastBackupAt = now;
      _lastBackupBytes = totalBytes;
      _lastBackupKeys = totalKeys;
      _hasPendingSync = false;
      await prefs.setString(_keyLastBackupAtIso, now.toIso8601String());
      await prefs.setInt(_keyLastBackupBytes, totalBytes);
      await prefs.setInt(_keyLastBackupKeys, totalKeys);
      await prefs.setBool(_keyPendingSync, false);

      _isBackingUp = false;
      notifyListeners();

      return BackupOperationResult(
        success: true,
        categoriesSynced: changedCategories,
        keysProcessed: totalKeys,
        approxBytes: totalBytes,
        message: 'Backup berhasil ($changedCategories kategori, $totalKeys item tersimpan).',
      );
    } on FirebaseException catch (e) {
      await _markPendingSync();
      _lastError = 'Gagal backup (${e.code}): ${e.message ?? 'Terjadi kesalahan'}';
      _isBackingUp = false;
      notifyListeners();
      return BackupOperationResult(
        success: false,
        queuedOffline: true,
        message: _lastError!,
      );
    } catch (e) {
      await _markPendingSync();
      _lastError = 'Gagal melakukan backup: $e';
      _isBackingUp = false;
      notifyListeners();
      return BackupOperationResult(
        success: false,
        queuedOffline: true,
        message: _lastError!,
      );
    }
  }

  /// Memeriksa ketersediaan backup di Firestore (hemat kuota: 1 read ke doc `metadata`)
  Future<BackupMetadataInfo> checkCloudBackup() async {
    final uid = currentUid;
    if (uid == null) return BackupMetadataInfo.empty();

    try {
      final metaDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('backups')
          .doc('metadata')
          .get();

      if (!metaDoc.exists || metaDoc.data() == null) {
        return BackupMetadataInfo.empty();
      }

      final data = metaDoc.data()!;
      DateTime? backupTime;
      if (data['updatedAt'] is Timestamp) {
        backupTime = (data['updatedAt'] as Timestamp).toDate();
      } else if (data['clientUpdatedAtIso'] is String) {
        backupTime = DateTime.tryParse(data['clientUpdatedAtIso'] as String);
      }

      return BackupMetadataInfo(
        exists: true,
        lastBackupAt: backupTime,
        totalKeys: (data['totalKeys'] as num?)?.toInt() ?? 0,
        approxBytes: (data['approxBytes'] as num?)?.toInt() ?? 0,
        categories: (data['categories'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        schemaVersion: (data['schemaVersion'] as num?)?.toInt() ?? 1,
        displayName: data['displayName'] as String?,
        email: data['email'] as String?,
      );
    } catch (e) {
      debugPrint('[BackupService] checkCloudBackup error: $e');
      return BackupMetadataInfo.empty();
    }
  }

  /// Memulihkan data dari Firestore ke SharedPreferences lokal secara aman.
  /// Jika [overwriteLocal] false, dilakukan penggabungan aman agar tidak menimpa data lebih baru
  /// dan menghindari duplikasi.
  Future<BackupOperationResult> restoreFromCloud({
    bool overwriteLocal = false,
  }) async {
    final uid = currentUid;
    if (uid == null) {
      return const BackupOperationResult(
        success: false,
        message: 'Silakan login terlebih dahulu untuk memulihkan data.',
      );
    }

    if (_isRestoring) {
      return const BackupOperationResult(
        success: false,
        message: 'Proses pemulihan sedang berlangsung.',
      );
    }

    _isRestoring = true;
    _lastError = null;
    notifyListeners();

    try {
      final online = await hasInternetConnection();
      if (!online) {
        _isRestoring = false;
        _lastError = 'Tidak ada koneksi internet untuk memulihkan data.';
        notifyListeners();
        return BackupOperationResult(success: false, message: _lastError!);
      }

      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('backups')
          .get();

      if (snap.docs.isEmpty) {
        _isRestoring = false;
        notifyListeners();
        return const BackupOperationResult(
          success: false,
          message: 'Tidak ditemukan data backup pada akun ini.',
        );
      }

      final prefs = await SharedPreferences.getInstance();
      int restoredCategories = 0;
      int restoredKeys = 0;
      int totalBytes = 0;
      DateTime? cloudTimestamp;

      for (final doc in snap.docs) {
        if (doc.id == 'metadata') {
          final meta = doc.data();
          if (meta['updatedAt'] is Timestamp) {
            cloudTimestamp = (meta['updatedAt'] as Timestamp).toDate();
          } else if (meta['clientUpdatedAtIso'] is String) {
            cloudTimestamp = DateTime.tryParse(meta['clientUpdatedAtIso'] as String);
          }
          continue;
        }

        if (!backupCategories.contains(doc.id)) continue;

        final data = doc.data();
        final payload = data['payload'];
        if (payload is! Map) continue;

        restoredCategories++;
        totalBytes += (data['approxBytes'] as num?)?.toInt() ?? 0;

        for (final entry in payload.entries) {
          final key = entry.key.toString();
          if (categorizeKey(key) == null) continue; // Tolak key tidak dikenal/sensitif

          final valWrapper = entry.value;
          if (valWrapper is! Map) continue;

          final typeCode = valWrapper['t']?.toString();
          final value = valWrapper['v'];
          if (typeCode == null || value == null) continue;

          await _restoreSingleKey(
            prefs: prefs,
            key: key,
            typeCode: typeCode,
            value: value,
            overwriteLocal: overwriteLocal,
          );
          restoredKeys++;
        }

        // Update hash kategori agar tidak langsung memicu backup ulang
        final typedPayload = payload.map((k, v) => MapEntry(k.toString(), v));
        await prefs.setString(
          '$_keyHashPrefix${doc.id}',
          computePayloadHash(typedPayload),
        );
      }

      if (restoredCategories == 0) {
        _isRestoring = false;
        notifyListeners();
        return const BackupOperationResult(
          success: false,
          message: 'Data backup kosong atau belum tersedia.',
        );
      }

      // Sinkronkan metadata backup lokal
      if (cloudTimestamp != null) {
        _lastBackupAt = cloudTimestamp;
        await prefs.setString(_keyLastBackupAtIso, cloudTimestamp.toIso8601String());
      }
      _lastBackupBytes = totalBytes;
      _lastBackupKeys = restoredKeys;
      _hasPendingSync = false;
      await prefs.setInt(_keyLastBackupBytes, totalBytes);
      await prefs.setInt(_keyLastBackupKeys, restoredKeys);
      await prefs.setBool(_keyPendingSync, false);

      // Muat ulang seluruh Provider & Service yang terdaftar
      await _runReloadCallbacks();

      _isRestoring = false;
      notifyListeners();

      return BackupOperationResult(
        success: true,
        categoriesSynced: restoredCategories,
        keysProcessed: restoredKeys,
        approxBytes: totalBytes,
        message: 'Pemulihan berhasil ($restoredKeys item data dari $restoredCategories kategori).',
      );
    } on FirebaseException catch (e) {
      _lastError = 'Gagal restore (${e.code}): ${e.message ?? 'Akses ditolak atau error jaringan'}';
      _isRestoring = false;
      notifyListeners();
      return BackupOperationResult(success: false, message: _lastError!);
    } catch (e) {
      _lastError = 'Gagal memulihkan data: $e';
      _isRestoring = false;
      notifyListeners();
      return BackupOperationResult(success: false, message: _lastError!);
    }
  }

  // ─── DATA PER AKUN ───

  /// UID akun pemilik data lokal saat ini (prefix 'backup_' tidak ikut dicadangkan).
  static const String _keyLocalDataOwnerUid = 'backup_local_data_owner_uid';

  /// Dipanggil setelah login berhasil, agar data di perangkat milik akun ini.
  ///
  /// - Akun yang sama login lagi: data lokal dipakai apa adanya.
  /// - Perangkat belum punya pemilik (instal baru / data dari sebelum login):
  ///   data lokal dipertahankan dan dilengkapi dari backup cloud akun ini.
  /// - Akun lain login di perangkat yang sama: data akun sebelumnya dihapus
  ///   dari perangkat (sudah dicadangkan saat logout), lalu data akun ini
  ///   dipulihkan dari cloud. Akun baru mulai dari data kosong.
  Future<void> prepareLocalDataForUser(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final owner = prefs.getString(_keyLocalDataOwnerUid) ?? '';
    if (owner == uid) return;

    final switchingAccount = owner.isNotEmpty;
    if (switchingAccount) {
      await clearLocalUserData();
    }
    await prefs.setString(_keyLocalDataOwnerUid, uid);

    BackupOperationResult? result;
    try {
      result = await restoreFromCloud(overwriteLocal: switchingAccount)
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      debugPrint('[BackupService] Restore saat login gagal: $e');
    }
    // Restore yang berhasil sudah memuat ulang semua Provider.
    if (switchingAccount && !(result?.success ?? false)) {
      await _runReloadCallbacks();
    }
  }

  /// Hapus data pengguna (semua key yang ikut backup) dari perangkat.
  Future<void> clearLocalUserData() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().toList()) {
      if (categorizeKey(key) != null || key.startsWith(_keyHashPrefix)) {
        await prefs.remove(key);
      }
    }
    _lastBackupAt = null;
    _lastBackupBytes = 0;
    _lastBackupKeys = 0;
    _hasPendingSync = false;
    await prefs.remove(_keyLastBackupAtIso);
    await prefs.remove(_keyLastBackupBytes);
    await prefs.remove(_keyLastBackupKeys);
    await prefs.setBool(_keyPendingSync, false);
    notifyListeners();
  }

  /// Cadangkan data sebelum logout. Mengembalikan `false` bila gagal
  /// (misalnya offline), agar pengguna bisa diberi tahu.
  Future<bool> backupBeforeSignOut() async {
    if (!isLoggedIn) return true;
    try {
      final result = await backupNow(force: true, silent: true)
          .timeout(const Duration(seconds: 20));
      return result.success;
    } catch (e) {
      debugPrint('[BackupService] Backup sebelum logout gagal: $e');
      return false;
    }
  }

  Future<void> _runReloadCallbacks() async {
    for (final cb in List.of(_reloadCallbacks)) {
      try {
        await cb();
      } catch (e) {
        debugPrint('[BackupService] Reload callback error: $e');
      }
    }
  }

  /// Menulis 1 key ke SharedPreferences dengan aturan merge aman
  Future<void> _restoreSingleKey({
    required SharedPreferences prefs,
    required String key,
    required String typeCode,
    required dynamic value,
    required bool overwriteLocal,
  }) async {
    // 1. Gabungkan StringList tanpa duplikasi (bookmark, streak dates, badges, kostum)
    if (typeCode == 'sl' && value is List) {
      final cloudList = value.map((e) => e.toString()).toList();
      if (overwriteLocal) {
        await prefs.setStringList(key, cloudList);
      } else {
        final localList = prefs.getStringList(key) ?? [];
        final merged = <String>{...localList, ...cloudList}.toList();
        await prefs.setStringList(key, merged);
      }
      return;
    }

    // 2. Gabungkan rencana puasa berdasarkan ID unik agar tidak duplikat
    if (key == 'muslim_habit_fasting_plans' && typeCode == 's' && value is String) {
      if (overwriteLocal) {
        await prefs.setString(key, value);
        return;
      }
      final localJson = prefs.getString(key);
      if (localJson == null || localJson.isEmpty) {
        await prefs.setString(key, value);
        return;
      }
      try {
        final localList = jsonDecode(localJson) as List;
        final cloudList = jsonDecode(value) as List;
        final Map<String, Map<String, dynamic>> mergedById = {};
        for (final item in localList) {
          if (item is Map<String, dynamic> && item['id'] != null) {
            mergedById[item['id'].toString()] = item;
          }
        }
        for (final item in cloudList) {
          if (item is Map<String, dynamic> && item['id'] != null) {
            mergedById[item['id'].toString()] = item;
          }
        }
        await prefs.setString(key, jsonEncode(mergedById.values.toList()));
        return;
      } catch (_) {
        await prefs.setString(key, value);
        return;
      }
    }

    // 3. Gabungkan custom habits berdasarkan ID unik
    if (key == 'muslim_habit_custom_habits_v1' && typeCode == 's' && value is String) {
      if (overwriteLocal) {
        await prefs.setString(key, value);
        return;
      }
      final localJson = prefs.getString(key);
      if (localJson == null || localJson.isEmpty) {
        await prefs.setString(key, value);
        return;
      }
      try {
        final localList = jsonDecode(localJson) as List;
        final cloudList = jsonDecode(value) as List;
        final Map<String, Map<String, dynamic>> mergedById = {};
        for (final item in localList) {
          if (item is Map<String, dynamic> && item['id'] != null) {
            mergedById[item['id'].toString()] = item;
          }
        }
        for (final item in cloudList) {
          if (item is Map<String, dynamic> && item['id'] != null) {
            mergedById[item['id'].toString()] = item;
          }
        }
        await prefs.setString(key, jsonEncode(mergedById.values.toList()));
        return;
      } catch (_) {
        await prefs.setString(key, value);
        return;
      }
    }

    // 4. Metrik progres numerik: ambil nilai tertinggi jika tidak overwriteLocal
    if (typeCode == 'i' && value is num) {
      final cloudInt = value.toInt();
      if (!overwriteLocal &&
          (key == 'user_points' ||
              key == 'user_level' ||
              key == 'streak_count' ||
              key == 'dhikr_stats' ||
              key == 'nunu_friendship_points' ||
              key == 'nunu_friendship_level')) {
        final localInt = prefs.getInt(key) ?? 0;
        await prefs.setInt(key, cloudInt > localInt ? cloudInt : localInt);
      } else {
        await prefs.setInt(key, cloudInt);
      }
      return;
    }

    // 5. Tipe dasar lainnya (String, double, bool)
    switch (typeCode) {
      case 's':
        if (value is String) {
          await prefs.setString(key, value);
        }
        break;
      case 'd':
        if (value is num) {
          await prefs.setDouble(key, value.toDouble());
        }
        break;
      case 'b':
        if (value is bool) {
          await prefs.setBool(key, value);
        }
        break;
    }
  }
}
