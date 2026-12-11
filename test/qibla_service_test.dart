import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_habit/services/qibla_service.dart';

void main() {
  group('QiblaService.calculateDirection', () {
    test('Jakarta sekitar 295 derajat', () {
      final dir = QiblaService.calculateDirection(-6.2, 106.816666);
      expect(dir, closeTo(295.15, 0.5));
    });

    test('Palembang sama dengan hasil API MyQuran (294.55)', () {
      final dir = QiblaService.calculateDirection(-2.976074, 104.775429);
      expect(dir, closeTo(294.55, 0.1));
    });

    test('hasil selalu di rentang 0 sampai 360', () {
      for (final coords in [
        [51.5072, -0.1276], // London
        [40.7128, -74.0060], // New York
        [-33.8688, 151.2093], // Sydney
      ]) {
        final dir = QiblaService.calculateDirection(coords[0], coords[1]);
        expect(dir, inInclusiveRange(0, 360));
      }
    });
  });
}
