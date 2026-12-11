import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/hari_besar_model.dart';

/// Service untuk mengambil daftar Hari-Hari Besar Islam dan Nasional
/// API: https://api.ahmadsanusi.com/v1/kalender/hari-besar?kategori=all
class KalenderIslamService {
  static final KalenderIslamService _instance = KalenderIslamService._internal();
  factory KalenderIslamService() => _instance;
  KalenderIslamService._internal();

  static const String _baseUrl = 'https://api.ahmadsanusi.com/v1/kalender/hari-besar?kategori=all';
  static const Duration _timeout = Duration(seconds: 8);

  List<HariBesarItem> _memoryCache = [];

  /// Mengambil semua daftar hari besar untuk tahun tertentu (atau semua)
  Future<List<HariBesarItem>> getHariBesar({int? year, bool forceRefresh = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = 'cache_hari_besar_${year ?? 'all'}_v1';

    if (!forceRefresh && _memoryCache.isNotEmpty) {
      if (year != null) {
        return _memoryCache.where((h) => h.dateTime?.year == year).toList();
      }
      return _memoryCache;
    }

    if (!forceRefresh) {
      final cachedJson = prefs.getString(cacheKey);
      if (cachedJson != null && cachedJson.isNotEmpty) {
        try {
          final list = jsonDecode(cachedJson) as List;
          _memoryCache = list
              .map((item) => HariBesarItem.fromJson(item as Map<String, dynamic>))
              .toList();
          return _memoryCache;
        } catch (_) {}
      }
    }

    try {
      final url = year != null ? '$_baseUrl&tahun=$year' : _baseUrl;
      final uri = Uri.parse(url);
      final response = await http.get(
        uri,
        headers: {'User-Agent': 'MuslimHabit-App/1.0'},
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final listRaw = (decoded['data'] as List?) ?? [];

        final result = listRaw
            .map((item) => HariBesarItem.fromJson(item as Map<String, dynamic>))
            .toList();

        _memoryCache = result;
        await prefs.setString(
          cacheKey,
          jsonEncode(result.map((e) => e.toJson()).toList()),
        );

        return result;
      }
    } catch (e) {
      debugPrint('[KalenderIslamService] Error fetching hari besar: $e');
    }

    // Fallback cache
    final fallbackJson = prefs.getString(cacheKey);
    if (fallbackJson != null && fallbackJson.isNotEmpty) {
      try {
        final list = jsonDecode(fallbackJson) as List;
        _memoryCache = list
            .map((item) => HariBesarItem.fromJson(item as Map<String, dynamic>))
            .toList();
        return _memoryCache;
      } catch (_) {}
    }

    return [];
  }

  /// Cari hari besar berdasarkan tanggal spesifik (DateTime)
  HariBesarItem? findForDate(DateTime date, List<HariBesarItem> list) {
    final dateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    try {
      return list.firstWhere((h) => h.date == dateStr);
    } catch (_) {
      return null;
    }
  }
}
