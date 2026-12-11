import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:muslim_habit/services/storage_service.dart';
import 'package:muslim_habit/core/utils/streak_helper.dart';
import 'package:muslim_habit/providers/habit_provider.dart';
import 'package:muslim_habit/services/habit_progress_service.dart';

import 'helpers/fake_platforms.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('HabitProvider', () {
    late StorageService storageService;

    setUp(() async {
      setUpFakePlatforms();
      SharedPreferences.setMockInitialValues({});
      storageService = await StorageService.init();
    });

    test('tidak ada habit yang sudah selesai pada pemasangan baru', () {
      final habitProvider = HabitProvider(storageService);
      expect(habitProvider.allHabits.where((h) => h.isCompleted), isEmpty);
    });

    test('Booster 2x XP aktif menggandakan poin, dan membatalkan menarik poin yang sama', () async {
      final expires = DateTime.now().add(const Duration(hours: 24));
      await storageService.setBoosterExpiresAt(expires.millisecondsSinceEpoch);

      final habitProvider = HabitProvider(storageService);
      expect(habitProvider.isPointBoosterActive, isTrue);
      final initialPoints = habitProvider.userPoints;
      final ashar = habitProvider.allHabits.firstWhere((h) => h.id == 'ashar');

      habitProvider.toggleHabit('ashar');
      expect(habitProvider.userPoints, initialPoints + ashar.points * 2);

      // Booster habis sebelum habit dibatalkan: poin ganda tetap ditarik penuh.
      await storageService.setBoosterExpiresAt(null);
      habitProvider.toggleHabit('ashar');
      expect(habitProvider.userPoints, initialPoints);
    });

    test('Tanpa booster, poin habit tidak digandakan', () {
      final habitProvider = HabitProvider(storageService);
      expect(habitProvider.isPointBoosterActive, isFalse);
      final initialPoints = habitProvider.userPoints;
      final dzuhur = habitProvider.allHabits.firstWhere((h) => h.id == 'dzuhur');

      habitProvider.toggleHabit('dzuhur');
      expect(habitProvider.userPoints, initialPoints + dzuhur.points);
    });

    test('Mencatat sholat Maghrib dari fitur Sholat mencentang habit maghrib', () {
      final habitProvider = HabitProvider(storageService);

      habitProvider.markFeatureHabitCompleted('maghrib');
      expect(habitProvider.allHabits.firstWhere((h) => h.id == 'maghrib').isCompleted, isTrue);
    });

    test('Saldo bintang 0 tetap 0 setelah aplikasi dibuka ulang', () async {
      await storageService.setUserPoints(0);
      final habitProvider = HabitProvider(storageService);
      expect(habitProvider.userPoints, 0);
    });

    test('Habit yang dicentang di halaman Habit ikut menaikkan progres kategori', () async {
      final habitProvider = HabitProvider(storageService);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(habitProvider.todayCategoriesStatus['Doa'], isFalse);

      habitProvider.toggleHabit('doa_pagi');
      habitProvider.toggleHabit('dzuhur');
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final status = await HabitProgressService.checkTodayHabitCategories();
      expect(status['Doa'], isTrue);
      expect(status['Shalat'], isTrue);
      expect(status['Dzikir'], isFalse);
    });

    test('Membaca doa dan ayat dari fiturnya mencentang habit Doa dan Target Baca', () {
      final habitProvider = HabitProvider(storageService);

      habitProvider.markFeatureHabitCompleted('doa');
      habitProvider.markFeatureHabitCompleted('quran');
      habitProvider.markFeatureHabitCompleted('puasa');

      final doaDone = habitProvider.allHabits
          .where((h) => h.categoryGroup == 'Doa' && h.isCompleted)
          .length;
      expect(doaDone, 1);
      expect(habitProvider.allHabits.firstWhere((h) => h.id == 'target_baca').isCompleted, isTrue);
      expect(habitProvider.allHabits.firstWhere((h) => h.id == 'puasa').isCompleted, isTrue);
    });

    test('Lewat tengah malam, centang kemarin tidak tersalin ke hari ini', () async {
      final habitProvider = HabitProvider(storageService);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final today = StreakHelper.formatDate(DateTime.now());

      // Hari sebelumnya: Subuh dicentang, lalu aplikasi tetap terbuka sampai besok.
      habitProvider.toggleHabit('subuh');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await storageService.setDailyCompletedHabitIds(today, []);
      habitProvider.debugSetStatusDateKey('2000-01-01');

      habitProvider.toggleHabit('dzuhur');
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(storageService.getDailyCompletedHabitIds(today), ['dzuhur']);
      expect(habitProvider.allHabits.firstWhere((h) => h.id == 'subuh').isCompleted, isFalse);
    });
  });
}
