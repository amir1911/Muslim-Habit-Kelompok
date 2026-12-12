import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_habit/models/fasting_plan.dart';

void main() {
  group('Nada alarm puasa', () {
    test('Setiap nada punya suara sendiri (tidak ada dua nama untuk satu file)', () {
      for (final list in [FastingRingtones.sahur, FastingRingtones.iftar]) {
        final files = list.map((r) => r.rawName).toList();
        expect(files.toSet().length, files.length);
      }
    });

    test('Nada sahur tidak memakai adzan', () {
      expect(FastingRingtones.sahur.any((r) => r.rawName.contains('adzan')), isFalse);
    });

    test('"Bedug & Adzan" memakai file gabungan bedug + adzan', () {
      final r = FastingRingtones.find('Bedug & Adzan');
      expect(r.rawName, 'bedug_adzan');
      expect(FastingRingtones.find('Adzan Maghrib').rawName, 'adzan');
    });

    test('Semua file nada ada di assets dan di res/raw Android', () {
      for (final r in [...FastingRingtones.sahur, ...FastingRingtones.iftar]) {
        expect(File(r.assetPath).existsSync(), isTrue, reason: r.assetPath);
        expect(File('android/app/src/main/res/raw/${r.rawName}.${r.extension}').existsSync(), isTrue,
            reason: r.rawName);
      }
    });

    test('Pilihan lama yang sudah tidak ada diganti nada bawaan', () {
      final config = FastingAlarmConfig.fromJson({
        'sahurRingtone': 'Adzan Madinah',
        'iftarRingtone': 'Bedug Sahur',
      });
      expect(config.sahurRingtone, 'Bedug Sahur');
      expect(config.iftarRingtone, 'Bedug & Adzan');
      expect(FastingAlarmConfig.fromJson({'sahurRingtone': 'Nada Lembut'}).sahurRingtone,
          'Nada Lembut');
    });
  });
}
