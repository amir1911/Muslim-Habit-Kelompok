import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/puasa_api_model.dart';

/// Service untuk integrasi API Kalender & Jadwal Puasa
/// API: https://api.ahmadsanusi.com/v1/kalender/hari-ini
/// API: https://api.ahmadsanusi.com/v1/kalender/puasa?bulan={m}&tahun={y}
class FastingApiService {
  static final FastingApiService _instance = FastingApiService._internal();
  factory FastingApiService() => _instance;
  FastingApiService._internal();

  static const String _baseUrl = 'https://api.ahmadsanusi.com/v1/kalender';
  static const String _cacheKeyHariIni = 'cache_kalender_hari_ini_v1';
  static const Duration _timeout = Duration(seconds: 8);

  /// Mengambil data kalender hari ini (status puasa, tanggal hijriah, puasa terdekat)
  Future<KalenderHariIniData?> getHariIni({bool forceRefresh = false}) async {
    final prefs = await SharedPreferences.getInstance();

    if (!forceRefresh) {
      final cachedJson = prefs.getString(_cacheKeyHariIni);
      if (cachedJson != null && cachedJson.isNotEmpty) {
        try {
          final map = jsonDecode(cachedJson) as Map<String, dynamic>;
          final cachedDate = map['hari_ini']?['tanggal_masehi']?.toString();
          final todayStr = DateTime.now().toIso8601String().substring(0, 10);
          if (cachedDate == todayStr) {
            return KalenderHariIniData.fromJson(map);
          }
        } catch (_) {}
      }
    }

    try {
      final uri = Uri.parse('$_baseUrl/hari-ini');
      final response = await http.get(
        uri,
        headers: {'User-Agent': 'MuslimHabit-App/1.0'},
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final data = decoded['data'] as Map<String, dynamic>?;
        if (data != null) {
          // Simpan ke cache lokal
          await prefs.setString(_cacheKeyHariIni, jsonEncode(data));
          return KalenderHariIniData.fromJson(data);
        }
      }
    } catch (e) {
      debugPrint('[FastingApiService] Error fetching hari-ini: $e');
    }

    // Fallback: baca cache lokal apa pun yang ada jika offline
    final fallbackJson = prefs.getString(_cacheKeyHariIni);
    if (fallbackJson != null && fallbackJson.isNotEmpty) {
      try {
        final map = jsonDecode(fallbackJson) as Map<String, dynamic>;
        return KalenderHariIniData.fromJson(map);
      } catch (_) {}
    }

    return null;
  }

  /// Mengambil jadwal puasa sunnah & wajib untuk bulan dan tahun tertentu
  Future<List<JadwalPuasaDayItem>> getJadwalPuasaBulan(
    int month,
    int year, {
    bool forceRefresh = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = 'cache_jadwal_puasa_${year}_$month';

    if (!forceRefresh) {
      final cachedJson = prefs.getString(cacheKey);
      if (cachedJson != null && cachedJson.isNotEmpty) {
        try {
          final list = jsonDecode(cachedJson) as List;
          return list
              .map((item) => JadwalPuasaDayItem.fromJson(item as Map<String, dynamic>))
              .toList();
        } catch (_) {}
      }
    }

    try {
      final uri = Uri.parse('$_baseUrl/puasa?bulan=$month&tahun=$year');
      final response = await http.get(
        uri,
        headers: {'User-Agent': 'MuslimHabit-App/1.0'},
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final data = decoded['data'] as Map<String, dynamic>?;
        final listRaw = (data?['jadwal_puasa'] as List?) ?? [];

        final List<JadwalPuasaDayItem> result = listRaw
            .map((item) => JadwalPuasaDayItem.fromJson(item as Map<String, dynamic>))
            .toList();

        // Simpan cache
        await prefs.setString(
          cacheKey,
          jsonEncode(result.map((e) => e.toJson()).toList()),
        );

        return result;
      }
    } catch (e) {
      debugPrint('[FastingApiService] Error fetching jadwal puasa bulan $month/$year: $e');
    }

    // Fallback cache
    final fallbackJson = prefs.getString(cacheKey);
    if (fallbackJson != null && fallbackJson.isNotEmpty) {
      try {
        final list = jsonDecode(fallbackJson) as List;
        return list
            .map((item) => JadwalPuasaDayItem.fromJson(item as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }

    return [];
  }
}
