import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_notification_model.dart';

/// Provider Pengelola Notifikasi Muslim Habit
/// Terintegrasi dengan SharedPreferences lokal & Cloud Firestore
class NotificationProvider extends ChangeNotifier {
  static const String _keyNotifications = 'muslim_habit_notifications_v1';
  static NotificationProvider? _instance;
  static NotificationProvider? get instance => _instance;

  List<AppNotificationModel> _notifications = [];
  bool _isLoading = false;

  NotificationProvider() {
    _instance = this;
    _loadNotifications();
  }

  Future<void> reloadFromStorage() async {
    await _loadNotifications();
  }

  List<AppNotificationModel> get notifications => List.unmodifiable(_notifications);
  bool get isLoading => _isLoading;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  /// Inisialisasi & Muat notifikasi dari SharedPreferences dan Firestore
  Future<void> _loadNotifications() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final localJson = prefs.getString(_keyNotifications);
      final Map<String, AppNotificationModel> notifMap = {};

      if (localJson != null && localJson.isNotEmpty) {
        final List<dynamic> list = jsonDecode(localJson) as List<dynamic>;
        for (final item in list) {
          final m = AppNotificationModel.fromMap(item as Map<String, dynamic>);
          notifMap[m.id] = m;
        }
      }

      // Impor riwayat dari smart_notification_history_v1 jika ada
      final historyJson = prefs.getString('smart_notification_history_v1');
      if (historyJson != null && historyJson.isNotEmpty) {
        try {
          final List<dynamic> hList = jsonDecode(historyJson) as List<dynamic>;
          for (final h in hList) {
            final hMap = h as Map<String, dynamic>;
            final hId = hMap['id']?.toString() ?? 'hist_${DateTime.now().millisecondsSinceEpoch}';
            if (!notifMap.containsKey(hId)) {
              final target = (hMap['target'] ?? '').toString().toLowerCase();
              AppNotificationCategory cat = AppNotificationCategory.info;
              if (target.contains('streak')) {
                cat = AppNotificationCategory.streak;
              } else if (target.contains('habit') || target.contains('progress')) {
                cat = AppNotificationCategory.habit;
              } else if (target.contains('sholat') ||
                  target.contains('adzan') ||
                  target.contains('subuh') ||
                  target.contains('dzuhur') ||
                  target.contains('ashar') ||
                  target.contains('maghrib') ||
                  target.contains('isya') ||
                  target.contains('dzikir') ||
                  target.contains('doa') ||
                  target.contains('sahur') ||
                  target.contains('imsak') ||
                  target.contains('puasa')) {
                cat = AppNotificationCategory.ibadah;
              }

              final tsStr = hMap['timestamp']?.toString();
              final ts = tsStr != null ? DateTime.tryParse(tsStr) ?? DateTime.now() : DateTime.now();

              notifMap[hId] = AppNotificationModel(
                id: hId,
                title: hMap['title']?.toString() ?? 'Muslim Habbit',
                message: hMap['body']?.toString() ?? '',
                category: cat,
                timestamp: ts,
                isRead: false,
              );
            }
          }
        } catch (_) {}
      }

      if (notifMap.isEmpty) {
        // Seed default notifikasi ibadah, habit, streak, dan info awal yang ramah
        for (final s in _generateInitialNotifications()) {
          notifMap[s.id] = s;
        }
      }

      _notifications = notifMap.values.toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

      await _saveLocal();
      notifyListeners();

      // Sinkronkan dengan Firestore di background
      _syncFromFirestore();
    } catch (e) {
      debugPrint('[NotificationProvider] Error loading notifications: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Tambah notifikasi baru
  Future<void> addNotification({
    required String title,
    required String message,
    required AppNotificationCategory category,
    String? id,
    DateTime? timestamp,
    String? route,
    Map<String, dynamic>? data,
  }) async {
    final notifId = id ?? 'notif_${DateTime.now().millisecondsSinceEpoch}';
    final existingIdx = _notifications.indexWhere((n) => n.id == notifId);

    final notif = AppNotificationModel(
      id: notifId,
      title: title,
      message: message,
      category: category,
      timestamp: timestamp ?? DateTime.now(),
      isRead: false,
      route: route,
      data: data,
    );

    if (existingIdx != -1) {
      _notifications[existingIdx] = notif;
    } else {
      _notifications.insert(0, notif);
    }

    _notifications.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    notifyListeners();
    await _saveLocal();
    await _syncToFirestore(notif);
  }

  /// Perekaman notifikasi statis untuk dipanggil dari service apa pun
  static Future<void> recordNotification({
    required String title,
    required String message,
    required AppNotificationCategory category,
    String? id,
    DateTime? timestamp,
    String? route,
    Map<String, dynamic>? data,
  }) async {
    if (_instance != null) {
      await _instance!.addNotification(
        title: title,
        message: message,
        category: category,
        id: id,
        timestamp: timestamp,
        route: route,
        data: data,
      );
    } else {
      try {
        final prefs = await SharedPreferences.getInstance();
        final localJson = prefs.getString(_keyNotifications);
        List<AppNotificationModel> list = [];
        if (localJson != null && localJson.isNotEmpty) {
          final decoded = jsonDecode(localJson) as List;
          list = decoded.map((e) => AppNotificationModel.fromMap(e as Map<String, dynamic>)).toList();
        }
        final notifId = id ?? 'notif_${DateTime.now().millisecondsSinceEpoch}';
        final idx = list.indexWhere((e) => e.id == notifId);
        final item = AppNotificationModel(
          id: notifId,
          title: title,
          message: message,
          category: category,
          timestamp: timestamp ?? DateTime.now(),
          isRead: false,
          route: route,
          data: data,
        );
        if (idx != -1) {
          list[idx] = item;
        } else {
          list.insert(0, item);
        }
        await prefs.setString(_keyNotifications, jsonEncode(list.map((e) => e.toMap()).toList()));
      } catch (e) {
        debugPrint('[NotificationProvider] recordNotification error: $e');
      }
    }
  }

  /// Tandai satu notifikasi sebagai sudah dibaca
  Future<void> markAsRead(String id) async {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx != -1 && !_notifications[idx].isRead) {
      _notifications[idx] = _notifications[idx].copyWith(isRead: true);
      notifyListeners();
      await _saveLocal();
      await _updateFirestoreReadStatus(id, true);
    }
  }

  /// Tandai semua notifikasi sebagai sudah dibaca
  Future<void> markAllAsRead() async {
    bool hasUnread = false;
    for (int i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].isRead) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
        hasUnread = true;
      }
    }

    if (hasUnread) {
      notifyListeners();
      await _saveLocal();
      await _updateAllFirestoreReadStatus();
    }
  }

  /// Hapus satu notifikasi
  Future<void> deleteNotification(String id) async {
    _notifications.removeWhere((n) => n.id == id);
    notifyListeners();
    await _saveLocal();
    await _deleteFromFirestore(id);
  }

  /// Hapus seluruh notifikasi
  Future<void> clearAll() async {
    _notifications.clear();
    notifyListeners();
    await _saveLocal();
    await _deleteAllFirestore();
  }

  // ── PENYIMPANAN LOKAL ──
  Future<void> _saveLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = jsonEncode(_notifications.map((n) => n.toMap()).toList());
      await prefs.setString(_keyNotifications, jsonStr);
    } catch (e) {
      debugPrint('[NotificationProvider] Error saving local notifications: $e');
    }
  }

  // ── INTEGRASI FIRESTORE ──
  String? get _userUid => FirebaseAuth.instance.currentUser?.uid;

  Future<void> _syncFromFirestore() async {
    final uid = _userUid;
    if (uid == null) return;

    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('notifications')
          .orderBy('timestamp', descending: true)
          .limit(30)
          .get();

      if (snap.docs.isNotEmpty) {
        final cloudNotifs = snap.docs.map((d) {
          final data = d.data();
          data['id'] = d.id;
          return AppNotificationModel.fromMap(data);
        }).toList();

        // Gabungkan dengan notifikasi lokal tanpa duplikat
        final Map<String, AppNotificationModel> map = {};
        for (final n in _notifications) {
          map[n.id] = n;
        }
        for (final n in cloudNotifs) {
          map[n.id] = n;
        }

        _notifications = map.values.toList()
          ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

        notifyListeners();
        await _saveLocal();
      }
    } catch (e) {
      debugPrint('[NotificationProvider] Firestore sync error: $e');
    }
  }

  Future<void> _syncToFirestore(AppNotificationModel notif) async {
    final uid = _userUid;
    if (uid == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('notifications')
          .doc(notif.id)
          .set(notif.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('[NotificationProvider] Firestore write error: $e');
    }
  }

  Future<void> _updateFirestoreReadStatus(String id, bool isRead) async {
    final uid = _userUid;
    if (uid == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('notifications')
          .doc(id)
          .set({'isRead': isRead}, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[NotificationProvider] Firestore update status error: $e');
    }
  }

  Future<void> _updateAllFirestoreReadStatus() async {
    final uid = _userUid;
    if (uid == null) return;

    try {
      final batch = FirebaseFirestore.instance.batch();
      final collection = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('notifications');

      final snap = await collection.where('isRead', isEqualTo: false).get();
      for (final doc in snap.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
    } catch (e) {
      debugPrint('[NotificationProvider] Firestore batch mark error: $e');
    }
  }

  Future<void> _deleteFromFirestore(String id) async {
    final uid = _userUid;
    if (uid == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('notifications')
          .doc(id)
          .delete();
    } catch (e) {
      debugPrint('[NotificationProvider] Firestore delete error: $e');
    }
  }

  Future<void> _deleteAllFirestore() async {
    final uid = _userUid;
    if (uid == null) return;

    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('notifications')
          .get();
      final batch = FirebaseFirestore.instance.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    } catch (e) {
      debugPrint('[NotificationProvider] Firestore clear error: $e');
    }
  }

  List<AppNotificationModel> _generateInitialNotifications() {
    final now = DateTime.now();
    return [
      AppNotificationModel(
        id: 'seed_1',
        title: 'Selamat Datang di Muslim Habit! 🌟',
        message: 'Awali harimu dengan niat ibadah dan kembangkan kebiasaan baik setiap hari bersama Nunu.',
        category: AppNotificationCategory.info,
        timestamp: now.subtract(const Duration(hours: 1)),
        isRead: false,
      ),
      AppNotificationModel(
        id: 'seed_2',
        title: 'Pengingat Sholat & Dzikir Harian',
        message: 'Jaga keistiqamahan sholat 5 waktu dan dzikir harianmu agar hatimu selalu tenang.',
        category: AppNotificationCategory.ibadah,
        timestamp: now.subtract(const Duration(hours: 3)),
        isRead: false,
      ),
      AppNotificationModel(
        id: 'seed_3',
        title: 'Jaga Streak Ibadahmu! 🔥',
        message: 'Selesaikan minimal 1 target ibadah hari ini agar streak-mu terus bertambah.',
        category: AppNotificationCategory.streak,
        timestamp: now.subtract(const Duration(hours: 6)),
        isRead: true,
      ),
    ];
  }
}
