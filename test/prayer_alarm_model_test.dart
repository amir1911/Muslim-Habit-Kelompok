import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_habit/models/prayer_alarm_model.dart';

void main() {
  group('Nada alarm salat', () {
    test('Alarm lama tanpa nada memakai nada alarm, bukan adzan', () {
      final model = PrayerAlarmModel.fromJson({
        'prayerKey': 'subuh',
        'name': 'Subuh',
        'customTime': '04:20',
        'isAlarmActive': true,
      });
      expect(model.ringtone, PrayerAlarmModel.defaultRingtone);
      expect(model.ringtone.contains('adzan'), isFalse);
    });

    test('Nada yang tidak dikenal diganti nada bawaan', () {
      final model = PrayerAlarmModel.fromJson({'ringtone': 'adzan'});
      expect(model.ringtone, PrayerAlarmModel.defaultRingtone);
    });

    test('Nada pilihan tersimpan dan terbaca lagi', () {
      const model = PrayerAlarmModel(prayerKey: 'isya', name: 'Isya', customTime: '19:00');
      final changed = model.copyWith(ringtone: 'bedug', isAlarmActive: false);
      final restored = PrayerAlarmModel.fromJson(changed.toJson());
      expect(restored.ringtone, 'bedug');
      expect(restored.isAlarmActive, isFalse);
    });

    test('Semua pilihan nada adalah file alarm, tidak ada adzan', () {
      expect(PrayerAlarmModel.ringtones.keys,
          containsAll(['genta_islami', 'nada_lembut', 'bel_tradisional', 'bedug']));
      expect(PrayerAlarmModel.ringtones.keys.any((k) => k.contains('adzan')), isFalse);
    });
  });
}
