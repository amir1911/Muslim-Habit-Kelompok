import 'package:flutter/material.dart';
import '../models/fasting_plan.dart';
import '../models/puasa_api_model.dart';
import '../services/fasting_service.dart';
import '../services/fasting_api_service.dart';
import '../services/fasting_alarm_service.dart';
import '../services/smart_notification_service.dart';
import '../services/habit_progress_service.dart';
import 'prayer_time_provider.dart';

class FastingProvider extends ChangeNotifier {
  final FastingService _fastingService;
  final FastingApiService _apiService = FastingApiService();
  final FastingAlarmService _alarmService = FastingAlarmService();
  PrayerTimeProvider? _prayerProvider;

  List<FastingPlan> _plans = [];
  FastingAlarmConfig _alarmConfig = const FastingAlarmConfig();
  DateTime _currentMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  bool _isLoading = true;

  // Data dari API Kalender & Puasa
  KalenderHariIniData? _todayApiData;
  List<JadwalPuasaDayItem> _apiJadwalPuasa = [];
  bool _isApiLoading = false;

  FastingProvider({FastingService? fastingService})
      : _fastingService = fastingService ?? FastingService() {
    loadData();
  }

  void updatePrayerProvider(PrayerTimeProvider prayerProvider) {
    _prayerProvider = prayerProvider;
  }

  List<FastingPlan> get plans => _plans;
  FastingAlarmConfig get alarmConfig => _alarmConfig;
  DateTime get currentMonth => _currentMonth;
  bool get isLoading => _isLoading;
  bool get isApiLoading => _isApiLoading;
  KalenderHariIniData? get todayApiData => _todayApiData;
  List<JadwalPuasaDayItem> get apiJadwalPuasa => List.unmodifiable(_apiJadwalPuasa);

  Future<void> loadData() async {
    _isLoading = true;
    notifyListeners();

    _plans = await _fastingService.getPlans();
    _alarmConfig = await _fastingService.getAlarmConfig();
    _isLoading = false;
    notifyListeners();

    _syncAlarms();
    await loadApiData();
  }

  /// Memuat data dari API hari-ini dan jadwal puasa bulan ini
  Future<void> loadApiData() async {
    _isApiLoading = true;
    notifyListeners();

    try {
      final results = await Future.wait([
        _apiService.getHariIni(),
        _apiService.getJadwalPuasaBulan(_currentMonth.month, _currentMonth.year),
      ]);

      _todayApiData = results[0] as KalenderHariIniData?;
      _apiJadwalPuasa = results[1] as List<JadwalPuasaDayItem>;
    } catch (e) {
      debugPrint('[FastingProvider] Error loadApiData: $e');
    } finally {
      _isApiLoading = false;
      notifyListeners();
    }
  }

  /// Memuat jadwal puasa saat bulan berganti
  Future<void> _fetchMonthApi() async {
    _isApiLoading = true;
    notifyListeners();

    try {
      _apiJadwalPuasa = await _apiService.getJadwalPuasaBulan(
        _currentMonth.month,
        _currentMonth.year,
      );
    } catch (e) {
      debugPrint('[FastingProvider] Error fetching month api: $e');
    } finally {
      _isApiLoading = false;
      notifyListeners();
    }
  }

  void setMonth(DateTime month) {
    _currentMonth = DateTime(month.year, month.month, 1);
    notifyListeners();
    _fetchMonthApi();
  }

  void nextMonth() {
    _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 1);
    notifyListeners();
    _fetchMonthApi();
  }

  void previousMonth() {
    _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1, 1);
    notifyListeners();
    _fetchMonthApi();
  }

  /// Ambil info puasa API untuk tanggal tertentu
  JadwalPuasaDayItem? getApiPuasaForDate(DateTime date) {
    final key =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    try {
      return _apiJadwalPuasa.firstWhere((item) => item.tanggalMasehi == key);
    } catch (_) {
      return null;
    }
  }

  List<FastingPlan> getPlansForCurrentMonth() {
    return _plans.where((p) {
      return p.date.year == _currentMonth.year && p.date.month == _currentMonth.month;
    }).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  FastingPlan? getPlanForDate(DateTime date) {
    final key = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    try {
      return _plans.firstWhere((p) => p.dateKey == key);
    } catch (_) {
      return null;
    }
  }

  Future<void> addPlan(FastingPlan plan) async {
    await _fastingService.addOrUpdatePlan(plan);
    _plans = await _fastingService.getPlans();
    notifyListeners();
    _syncAlarms();
  }

  Future<void> addPlans(List<FastingPlan> newPlans) async {
    for (final plan in newPlans) {
      await _fastingService.addOrUpdatePlan(plan);
    }
    _plans = await _fastingService.getPlans();
    notifyListeners();
    _syncAlarms();
  }

  Future<void> removePlan(String id) async {
    await _fastingService.removePlan(id);
    _plans = await _fastingService.getPlans();
    notifyListeners();
    _syncAlarms();
  }

  /// Menandai puasa selesai. Mengembalikan `false` bila jadwalnya belum tiba.
  ///
  /// Aktivitas puasa (progres kategori & streak) hanya dicatat untuk hari ini;
  /// menandai jadwal hari lain tidak boleh menambah progres hari ini.
  Future<bool> markCompleted(String id) async {
    final idx = _plans.indexWhere((p) => p.id == id);
    final plan = idx == -1 ? null : _plans[idx];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (plan != null) {
      final planDay = DateTime(plan.date.year, plan.date.month, plan.date.day);
      if (planDay.isAfter(today)) return false;
    }

    await _fastingService.markCompleted(id);
    if (plan != null &&
        plan.date.year == today.year &&
        plan.date.month == today.month &&
        plan.date.day == today.day) {
      await HabitProgressService.markPuasaActivityToday(plan.type.name);
    }
    _plans = await _fastingService.getPlans();
    notifyListeners();
    _syncAlarms();
    return true;
  }

  Future<void> markSkipped({
    required String id,
    required SkippedReason reason,
    String? notes,
  }) async {
    await _fastingService.markSkipped(
      id: id,
      reason: reason,
      notes: notes,
    );
    _plans = await _fastingService.getPlans();
    notifyListeners();
    _syncAlarms();
  }

  Future<void> updateAlarmConfig(FastingAlarmConfig config) async {
    _alarmConfig = config;
    await _fastingService.saveAlarmConfig(config);
    notifyListeners();
    _syncAlarms();
  }

  void _syncAlarms() {
    final imsak = _prayerProvider?.schedule.imsak ?? '04:29';
    final maghrib = _prayerProvider?.schedule.maghrib ?? '18:05';

    _alarmService.scheduleAlarmsForPlans(
      plans: _plans,
      config: _alarmConfig,
      imsakTimeStr: imsak,
      maghribTimeStr: maghrib,
    );

    // Sinkronkan juga ke SmartNotificationService
    try {
      final now = DateTime.now();
      final todayKey = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final tomorrow = now.add(const Duration(days: 1));
      final tomorrowKey = '${tomorrow.year}-${tomorrow.month.toString().padLeft(2, '0')}-${tomorrow.day.toString().padLeft(2, '0')}';

      FastingPlan? todayPlan;
      FastingPlan? tomorrowPlan;

      for (final p in _plans) {
        if (p.dateKey == todayKey) todayPlan = p;
        if (p.dateKey == tomorrowKey) tomorrowPlan = p;
      }

      SmartNotificationService().syncSmartFastingReminders(
        todayPlan: todayPlan,
        tomorrowPlan: tomorrowPlan,
        prayerSchedule: _prayerProvider?.schedule,
        alarmSahurEnabled: _alarmConfig.sahurAlarmEnabled,
        alarmIftarEnabled: _alarmConfig.iftarAlarmEnabled,
        ringtoneSahur: _alarmConfig.sahurRingtone,
        ringtoneIftar: _alarmConfig.iftarRingtone,
      );
    } catch (e) {
      debugPrint('Error syncing smart fasting reminders: $e');
    }
  }
}
