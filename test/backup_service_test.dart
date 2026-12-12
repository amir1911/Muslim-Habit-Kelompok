import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:muslim_habit/services/backup_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BackupService Key Categorization & Security', () {
    test('excludes sensitive keys, passwords, API caches, and internal backup keys', () {
      expect(BackupService.categorizeKey('user_auth_password'), isNull);
      expect(BackupService.categorizeKey('cached_prayer_schedule_v3'), isNull);
      expect(BackupService.categorizeKey('cached_all_surahs_list'), isNull);
      expect(BackupService.categorizeKey('cached_surah_detail_18'), isNull);
      expect(BackupService.categorizeKey('cache_jadwal_puasa_2026_12'), isNull);
      expect(BackupService.categorizeKey('adzan_played_2026-12-01_subuh'), isNull);
      expect(BackupService.categorizeKey('backup_last_sync_at_iso_v1'), isNull);
    });

    test('categorizes user data keys into proper Firestore backup categories', () {
      expect(BackupService.categorizeKey('user_points'), 'habit');
      expect(BackupService.categorizeKey('streak_count'), 'habit');
      expect(BackupService.categorizeKey('muslim_habit_custom_habits_v1'), 'habit');
      expect(BackupService.categorizeKey('prayer_done_record_2026-12-01_subuh'), 'habit');

      expect(BackupService.categorizeKey('quran_bookmarked_verses'), 'quran');
      expect(BackupService.categorizeKey('tilawah_current_page'), 'quran');
      expect(BackupService.categorizeKey('hapalan_progress_2_255'), 'quran');
      expect(BackupService.categorizeKey('khatam_active_plan_v1'), 'quran');

      expect(BackupService.categorizeKey('muslim_habit_fasting_plans'), 'puasa');
      expect(BackupService.categorizeKey('muslim_habit_fasting_alarm_config'), 'puasa');

      expect(BackupService.categorizeKey('nunu_equipped_costume'), 'mascot');
      expect(BackupService.categorizeKey('nunu_owned_accessories'), 'mascot');

      expect(BackupService.categorizeKey('dhikr_stats'), 'dzikir_doa');
      expect(BackupService.categorizeKey('favorite_doa_ids'), 'dzikir_doa');

      expect(BackupService.categorizeKey('user_display_name'), 'preferences_other');
      expect(BackupService.categorizeKey('saved_prayer_city'), 'preferences_other');
      expect(BackupService.categorizeKey('muslim_habit_notifications_v1'), 'preferences_other');
    });
  });

  group('BackupService Payload Collection & Hashing', () {
    test('collectBackupPayloads preserves types and excludes sensitive/cache keys', () async {
      SharedPreferences.setMockInitialValues({
        'user_points': 250,
        'streak_count': 7,
        'quran_bookmarked_verses': ['18:1', '18:10'],
        'reader_arabic_font_size': 26.5,
        'reader_show_tajwid': true,
        'user_display_name': 'Ahmad',
        'user_auth_password': 'secret_password_123',
        'cached_prayer_schedule_v3': '{"subuh":"04:30"}',
      });

      final payloads = await BackupService().collectBackupPayloads();

      expect(payloads['habit']!['user_points'], {'t': 'i', 'v': 250});
      expect(payloads['habit']!['streak_count'], {'t': 'i', 'v': 7});
      expect(payloads['quran']!['quran_bookmarked_verses'], {
        't': 'sl',
        'v': ['18:1', '18:10'],
      });
      expect(payloads['quran']!['reader_arabic_font_size'], {'t': 'd', 'v': 26.5});
      expect(payloads['quran']!['reader_show_tajwid'], {'t': 'b', 'v': true});
      expect(payloads['preferences_other']!['user_display_name'], {'t': 's', 'v': 'Ahmad'});

      // Pastikan data sensitif dan cache tidak ikut terbawa di kategori mana pun
      for (final catMap in payloads.values) {
        expect(catMap.containsKey('user_auth_password'), isFalse);
        expect(catMap.containsKey('cached_prayer_schedule_v3'), isFalse);
      }
    });

    test('computePayloadHash is order-independent and detects value changes', () {
      final mapA = {'b': 2, 'a': 1};
      final mapB = {'a': 1, 'b': 2};
      final mapC = {'a': 1, 'b': 3};

      expect(
        BackupService.computePayloadHash(mapA),
        equals(BackupService.computePayloadHash(mapB)),
      );
      expect(
        BackupService.computePayloadHash(mapA),
        isNot(equals(BackupService.computePayloadHash(mapC))),
      );
    });

    test('resolveDisplayName uses Firebase displayName first and falls back safely', () {
      expect(
        BackupService.resolveDisplayName(
          firebaseDisplayName: 'Ahmad Firebase',
          localDisplayName: 'Ahmad Lokal',
        ),
        equals('Ahmad Firebase'),
      );
      expect(
        BackupService.resolveDisplayName(
          firebaseDisplayName: '   ',
          localDisplayName: 'Ahmad Lokal',
        ),
        equals('Ahmad Lokal'),
      );
      expect(
        BackupService.resolveDisplayName(
          firebaseDisplayName: null,
          localDisplayName: null,
        ),
        equals(''),
      );
    });
  });

  group('Data lokal per akun', () {
    Future<SharedPreferences> seed(Map<String, Object> values) async {
      SharedPreferences.setMockInitialValues(values);
      return SharedPreferences.getInstance();
    }

    test('Akun lain masuk di perangkat yang sama: data akun sebelumnya dihapus', () async {
      final prefs = await seed({
        'backup_local_data_owner_uid': 'akun_a',
        'user_points': 500,
        'user_display_name': 'Akun A',
        'completed_habits_2026-12-12': <String>['subuh'],
        'cached_all_surahs_list': '[]',
      });

      await BackupService().prepareLocalDataForUser('akun_b');

      expect(prefs.getInt('user_points'), isNull);
      expect(prefs.getString('user_display_name'), isNull);
      expect(prefs.getStringList('completed_habits_2026-12-12'), isNull);
      // Cache umum (bukan data pengguna) tetap ada.
      expect(prefs.getString('cached_all_surahs_list'), '[]');
      expect(prefs.getString('backup_local_data_owner_uid'), 'akun_b');
    });

    test('Akun yang sama masuk lagi: data tidak disentuh', () async {
      final prefs = await seed({
        'backup_local_data_owner_uid': 'akun_a',
        'user_points': 500,
      });

      await BackupService().prepareLocalDataForUser('akun_a');

      expect(prefs.getInt('user_points'), 500);
    });

    test('Perangkat belum punya pemilik: data sebelum login dipertahankan', () async {
      final prefs = await seed({'user_points': 320});

      await BackupService().prepareLocalDataForUser('akun_baru');

      expect(prefs.getInt('user_points'), 320);
      expect(prefs.getString('backup_local_data_owner_uid'), 'akun_baru');
    });
  });
}
