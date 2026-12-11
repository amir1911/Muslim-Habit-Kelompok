import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_habit/models/quran_daily_recommendation.dart';

void main() {
  group('QuranDailyRecommendation 7-Day Mapping', () {
    test('returns exact recommended surah and ayah count for Monday through Sunday', () {
      // 2026-11-30 is Monday
      final monday = DateTime(2026, 11, 30);
      final tuesday = DateTime(2026, 12, 1);
      final wednesday = DateTime(2026, 12, 2);
      final thursday = DateTime(2026, 12, 3);
      final friday = DateTime(2026, 12, 4);
      final saturday = DateTime(2026, 12, 5);
      final sunday = DateTime(2026, 12, 6);

      final recMon = QuranDailyRecommendation.getForDate(monday);
      expect(recMon.dayName, 'Senin');
      expect(recMon.surahNumber, 55);
      expect(recMon.surahName, 'Ar-Rahman');
      expect(recMon.totalVerses, 78);

      final recTue = QuranDailyRecommendation.getForDate(tuesday);
      expect(recTue.dayName, 'Selasa');
      expect(recTue.surahNumber, 44);
      expect(recTue.surahName, 'Ad-Dukhan');
      expect(recTue.totalVerses, 59);

      final recWed = QuranDailyRecommendation.getForDate(wednesday);
      expect(recWed.dayName, 'Rabu');
      expect(recWed.surahNumber, 56);
      expect(recWed.surahName, 'Al-Waqiah');
      expect(recWed.totalVerses, 96);

      final recThu = QuranDailyRecommendation.getForDate(thursday);
      expect(recThu.dayName, 'Kamis');
      expect(recThu.surahNumber, 36);
      expect(recThu.surahName, 'Yasin');
      expect(recThu.totalVerses, 83);

      final recFri = QuranDailyRecommendation.getForDate(friday);
      expect(recFri.dayName, 'Jumat');
      expect(recFri.surahNumber, 18);
      expect(recFri.surahName, 'Al-Kahfi');
      expect(recFri.totalVerses, 110);

      final recSat = QuranDailyRecommendation.getForDate(saturday);
      expect(recSat.dayName, 'Sabtu');
      expect(recSat.surahNumber, 59);
      expect(recSat.surahName, 'Al-Hasyr');
      expect(recSat.totalVerses, 24);

      final recSun = QuranDailyRecommendation.getForDate(sunday);
      expect(recSun.dayName, 'Minggu');
      expect(recSun.surahNumber, 67);
      expect(recSun.surahName, 'Al-Mulk');
      expect(recSun.totalVerses, 30);
    });
  });
}
