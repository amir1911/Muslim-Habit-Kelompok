import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import '../models/qibla_info.dart';
import 'storage_service.dart';

class QiblaService {
  final StorageService? _storageService;
  static const String _baseUrl = 'https://api.myquran.com/v3/qibla';

  QiblaService({StorageService? storageService}) : _storageService = storageService;

  Future<QiblaInfo> getQiblaDirection(double latitude, double longitude) async {
    final latStr = latitude.toStringAsFixed(6);
    final lonStr = longitude.toStringAsFixed(6);
    final uri = Uri.parse('$_baseUrl/$latStr,$lonStr');

    final headers = {
      'Accept': 'application/json',
      'User-Agent': 'MuslimHabitApp/1.0',
    };

    try {
      final response = await http.get(uri, headers: headers).timeout(
        const Duration(seconds: 8),
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final qibla = QiblaInfo.fromJson(decoded, latitude, longitude);
          if (_storageService != null) {
            await _storageService.saveQibla(jsonEncode(qibla.toJson()));
          }
          return qibla;
        }
      }
    } catch (_) {
      // Fallback on network failure
    }

    // Offline / API gagal: koordinat pengguna sudah diketahui, jadi hitung arah
    // kiblat langsung di perangkat. Cache atau arah default Jakarta bisa milik
    // lokasi lain dan memberi arah yang salah.
    if (latitude.isFinite && longitude.isFinite) {
      return QiblaInfo(
        direction: calculateDirection(latitude, longitude),
        latitude: latitude,
        longitude: longitude,
      );
    }

    // Try reading cached data
    if (_storageService != null) {
      final cachedStr = _storageService.getSavedQibla();
      if (cachedStr != null) {
        try {
          final cachedJson = jsonDecode(cachedStr) as Map<String, dynamic>;
          return QiblaInfo.fromCache(cachedJson);
        } catch (_) {}
      }
    }

    return QiblaInfo.defaultInfo();
  }

  /// Koordinat Ka'bah, Makkah.
  static const double kaabaLatitude = 21.422487;
  static const double kaabaLongitude = 39.826206;

  /// Arah kiblat (derajat dari utara sejati, 0–360) untuk sebuah koordinat,
  /// memakai sudut awal lintasan great-circle menuju Ka'bah.
  static double calculateDirection(double latitude, double longitude) {
    double toRad(double deg) => deg * math.pi / 180;
    final phi1 = toRad(latitude);
    final phi2 = toRad(kaabaLatitude);
    final deltaLambda = toRad(kaabaLongitude - longitude);

    final y = math.sin(deltaLambda) * math.cos(phi2);
    final x = math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(deltaLambda);
    final bearing = math.atan2(y, x) * 180 / math.pi;
    return (bearing + 360) % 360;
  }
}
