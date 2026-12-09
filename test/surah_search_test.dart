import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_habit/models/surah_item.dart';

void main() {
  final sampleSurahs = [
    SurahItem(
      number: 1,
      nameLatin: 'Al-Faatiha',
      nameArabic: 'الفاتحة',
      nameId: 'Al-Fatihah',
      translation: 'Pembukaan',
      numberOfAyahs: 7,
      revelation: 'Makkiyah',
    ),
    SurahItem(
      number: 2,
      nameLatin: 'Al-Baqarah',
      nameArabic: 'البقرة',
      nameId: 'Al-Baqarah',
      translation: 'Sapi Betina',
      numberOfAyahs: 286,
      revelation: 'Madaniyah',
    ),
    SurahItem(
      number: 36,
      nameLatin: 'Yasin',
      nameArabic: 'يس',
      nameId: 'Yasin',
      translation: 'Yasin',
      numberOfAyahs: 83,
      revelation: 'Makkiyah',
    ),
  ];

  group('SurahItem.matchesQuery', () {
    test('matches Al-Fatihah by name (case-insensitive & without hyphen)', () {
      expect(sampleSurahs[0].matchesQuery('Al-Fatihah'), isTrue);
      expect(sampleSurahs[0].matchesQuery('al fatihah'), isTrue);
      expect(sampleSurahs[0].matchesQuery('FATIH'), isTrue);
    });

    test('matches surah by number 36', () {
      final results = sampleSurahs.where((s) => s.matchesQuery('36')).toList();
      expect(results.length, 1);
      expect(results.first.nameLatin, 'Yasin');
    });

    test('matches surah by partial name and Arabic name', () {
      expect(sampleSurahs[1].matchesQuery('baqa'), isTrue);
      expect(sampleSurahs[1].matchesQuery('البقرة'), isTrue);
      expect(sampleSurahs[2].matchesQuery('yas'), isTrue);
    });

    test('returns false when query does not match any surah', () {
      final results = sampleSurahs.where((s) => s.matchesQuery('xyz123')).toList();
      expect(results, isEmpty);
    });

    test('empty or whitespace query matches all surahs', () {
      final results = sampleSurahs.where((s) => s.matchesQuery('   ')).toList();
      expect(results.length, 3);
    });
  });
}
