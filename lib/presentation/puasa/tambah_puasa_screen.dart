import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/utils/hijri_helper.dart';
import '../../core/widgets/custom_back_button.dart';
import '../../models/fasting_plan.dart';
import '../../models/puasa_api_model.dart';
import '../../providers/fasting_provider.dart';
import '../../services/fasting_api_service.dart';
import 'pengaturan_alarm_puasa_screen.dart';

class TambahPuasaScreen extends StatefulWidget {
  const TambahPuasaScreen({super.key});

  @override
  State<TambahPuasaScreen> createState() => _TambahPuasaScreenState();
}

class _TambahPuasaScreenState extends State<TambahPuasaScreen> {
  // Mode Puasa: Standar / API vs Custom
  bool _isCustomMode = false;
  FastingType _selectedType = FastingType.seninKamis;
  String? _selectedApiPuasaName;

  DateTime _currentMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  final Set<DateTime> _selectedDates = {};

  // Form Controllers untuk Puasa Custom
  final TextEditingController _customNameController = TextEditingController();
  final TextEditingController _customNotesController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  // API Data
  final FastingApiService _apiService = FastingApiService();
  List<JadwalPuasaDayItem> _monthApiPuasa = [];
  bool _isLoadingApi = false;

  @override
  void initState() {
    super.initState();
    _fetchApiPuasa();
    _applyDefaultDatesForType(_selectedType);
  }

  @override
  void dispose() {
    _customNameController.dispose();
    _customNotesController.dispose();
    super.dispose();
  }

  Future<void> _fetchApiPuasa() async {
    setState(() => _isLoadingApi = true);
    try {
      final list = await _apiService.getJadwalPuasaBulan(
        _currentMonth.month,
        _currentMonth.year,
      );
      if (mounted) {
        setState(() {
          _monthApiPuasa = list;
          _isLoadingApi = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingApi = false);
    }
  }

  void _applyDefaultDatesForType(FastingType type) {
    if (_isCustomMode) return;
    _selectedDates.clear();

    if (type == FastingType.seninKamis) {
      final mondaysThursdays = HijriHelper.getMondaysAndThursdays(
        _currentMonth.year,
        _currentMonth.month,
      );
      _selectedDates.addAll(mondaysThursdays);
    } else if (type == FastingType.daud) {
      final daudDays = HijriHelper.getDaudFastingDays(
        DateTime(_currentMonth.year, _currentMonth.month, 1),
        10,
      );
      _selectedDates.addAll(daudDays.where((d) => d.month == _currentMonth.month));
    } else if (type == FastingType.syawal) {
      for (int i = 2; i <= 7; i++) {
        _selectedDates.add(DateTime(_currentMonth.year, _currentMonth.month, i));
      }
    }
    setState(() {});
  }

  void _applyApiPuasaDates(String puasaName) {
    _selectedDates.clear();
    for (final dayItem in _monthApiPuasa) {
      final hasMatch = dayItem.puasa.any(
        (p) => p.nama.toLowerCase().contains(puasaName.toLowerCase()),
      );
      if (hasMatch && dayItem.date != null) {
        _selectedDates.add(dayItem.date!);
      }
    }
    setState(() {});
  }

  void _toggleDateSelection(DateTime date) {
    setState(() {
      final normalized = DateTime(date.year, date.month, date.day);
      if (_selectedDates.any((d) => _isSameDay(d, normalized))) {
        _selectedDates.removeWhere((d) => _isSameDay(d, normalized));
      } else {
        if (!_isCustomMode &&
            _selectedType == FastingType.syawal &&
            _selectedDates.length >= 6) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Puasa Syawal dianjurkan 6 hari.')),
          );
          return;
        }
        _selectedDates.add(normalized);
      }
    });
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  JadwalPuasaDayItem? _getApiInfoForDate(DateTime date) {
    final key =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    try {
      return _monthApiPuasa.firstWhere((e) => e.tanggalMasehi == key);
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveDirectly(BuildContext context) async {
    if (_isCustomMode) {
      if (_customNameController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Harap masukkan nama puasa custom terlebih dahulu.'),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
        return;
      }
    }

    if (_selectedDates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih minimal satu tanggal puasa pada kalender.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    final fastingProvider = context.read<FastingProvider>();
    final type = _isCustomMode ? FastingType.custom : _selectedType;
    final customName = _isCustomMode
        ? _customNameController.text.trim()
        : (_selectedApiPuasaName ?? type.displayName);
    final notes = _isCustomMode ? _customNotesController.text.trim() : null;

    final newPlans = _selectedDates.map((date) {
      return FastingPlan(
        id: 'plan_${date.millisecondsSinceEpoch}_${DateTime.now().microsecond}',
        date: DateTime(date.year, date.month, date.day),
        type: type,
        customName: customName,
        notes: notes,
        status: FastingStatus.planned,
      );
    }).toList();

    await fastingProvider.addPlans(newPlans);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Berhasil menyimpan target $customName (${_selectedDates.length} hari)! 🌙'),
        backgroundColor: const Color(0xFF518427),
        behavior: SnackBarBehavior.floating,
      ),
    );

    Navigator.of(context).pop();
  }

  void _proceedToAlarm(BuildContext context) {
    if (_isCustomMode) {
      if (_customNameController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Harap masukkan nama puasa custom terlebih dahulu.'),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
        return;
      }
    }

    if (_selectedDates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih minimal satu tanggal puasa pada kalender.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    final type = _isCustomMode ? FastingType.custom : _selectedType;
    final customName = _isCustomMode
        ? _customNameController.text.trim()
        : (_selectedApiPuasaName ?? type.displayName);
    final notes = _isCustomMode ? _customNotesController.text.trim() : null;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PengaturanAlarmPuasaScreen(
          selectedType: type,
          selectedDates: _selectedDates.toList(),
          customName: customName,
          notes: notes,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hijriRange = HijriHelper.getHijriMonthRangeForGregorianMonth(
      _currentMonth.year,
      _currentMonth.month,
    );
    final monthName = HijriHelper.getMonthNameIndonesian(_currentMonth.month);

    // Ambil puasa unik dari API di bulan berjalan selain Senin/Kamis
    final apiSunnahMap = <String, String>{};
    for (final dayItem in _monthApiPuasa) {
      for (final p in dayItem.puasa) {
        if (!p.nama.toLowerCase().contains('senin') && !p.nama.toLowerCase().contains('kamis')) {
          apiSunnahMap[p.nama] = p.keutamaan.isNotEmpty
              ? p.keutamaan
              : 'Jadwal puasa sunnah kalender Islam';
        }
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAF8),
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: const Color(0xFF518427),
        elevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        leading: const Padding(
          padding: EdgeInsets.only(left: 8),
          child: CustomBackButton(),
        ),
        title: Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Tambah Puasa',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                'Jadwal & Target Puasa Bulan Ini',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (_isLoadingApi)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Section 1: Pilih Jenis Puasa ──
            Text(
              'Pilih Jenis Puasa',
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Pilih jadwal sunnah atau buat target puasa custom',
              style: GoogleFonts.inter(
                fontSize: 11.5,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 12),

            // Pilihan Bawaan
            _buildFastingTypeCard(
              type: FastingType.seninKamis,
              title: 'Senin - Kamis',
              subtitle: 'Sesuai sunnah Rasulullah SAW.',
            ),
            const SizedBox(height: 10),
            _buildFastingTypeCard(
              type: FastingType.daud,
              title: 'Puasa Daud',
              subtitle: 'Sehari berpuasa, sehari berbuka.',
            ),
            const SizedBox(height: 10),
            _buildFastingTypeCard(
              type: FastingType.syawal,
              title: 'Puasa Syawal',
              subtitle: '6 hari setelah Idul Fitri.',
            ),

            // Pilihan Dinamis dari API (misal Ayyamul Bidh / puasa sunnah khusus)
            ...apiSunnahMap.entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _buildApiFastingTypeCard(
                  name: entry.key,
                  subtitle: entry.value,
                ),
              );
            }),

            const SizedBox(height: 10),

            // Pilihan Baru: "Puasa Custom / Tambah Puasa Sendiri"
            _buildCustomFastingToggleCard(),

            // Form Puasa Custom (tampil ketika opsi custom dipilih)
            if (_isCustomMode) ...[
              const SizedBox(height: 14),
              _buildCustomFastingForm(),
            ],

            const SizedBox(height: 24),

            // ── Section 2: Target Puasa (Kalender Target) ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Target Puasa',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Pilih hari puasa pada kalender (bisa pilih beberapa)',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF7E0),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFD4E5CC)),
                  ),
                  child: Text(
                    '${_selectedDates.length} Hari',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF3B6114),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Kalender Pemilihan Tanggal
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Bulan & Navigasi
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$monthName ${_currentMonth.year}',
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF1E293B),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              hijriRange,
                              style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        children: [
                          IconButton(
                            onPressed: () {
                              setState(() {
                                _currentMonth = DateTime(
                                  _currentMonth.year,
                                  _currentMonth.month - 1,
                                  1,
                                );
                              });
                              _fetchApiPuasa();
                            },
                            icon: const Icon(Icons.chevron_left_rounded, size: 20),
                            style: IconButton.styleFrom(
                              backgroundColor: const Color(0xFFF1F5F9),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              padding: const EdgeInsets.all(6),
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            onPressed: () {
                              setState(() {
                                _currentMonth = DateTime(
                                  _currentMonth.year,
                                  _currentMonth.month + 1,
                                  1,
                                );
                              });
                              _fetchApiPuasa();
                            },
                            icon: const Icon(Icons.chevron_right_rounded, size: 20),
                            style: IconButton.styleFrom(
                              backgroundColor: const Color(0xFFF1F5F9),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              padding: const EdgeInsets.all(6),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 10),

                  // Header Hari
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: const [
                      _DayHeader('Min'),
                      _DayHeader('Sen'),
                      _DayHeader('Sel'),
                      _DayHeader('Rab'),
                      _DayHeader('Kam'),
                      _DayHeader('Jum'),
                      _DayHeader('Sab'),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Grid Pemilihan Tanggal
                  _buildSelectionGrid(),

                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 8),

                  // Legenda Warna
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      _buildLegendItem(const Color(0xFF518427), 'Pilihan Kamu'),
                      _buildLegendItem(const Color(0xFFFEF08A), 'Jadwal Sunnah', isBorder: true),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Section 3: Kotak Motivasi ──
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.eco_rounded, color: Color(0xFF16A34A), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _selectedDates.isEmpty
                          ? 'Silakan tentukan jenis puasa dan pilih tanggal pada kalender untuk memulai targetmu.'
                          : 'Insya Allah, kamu akan berpuasa selama ${_selectedDates.length} hari. Tetap semangat mengumpulkan pahala kebaikan!',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: const Color(0xFF166534),
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _selectedDates.isEmpty ? null : () => _saveDirectly(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF518427),
                    side: const BorderSide(color: Color(0xFF518427), width: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    'Simpan Target',
                    style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _selectedDates.isEmpty ? null : () => _proceedToAlarm(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF518427),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    'Atur Alarm',
                    style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Card Pilihan Puasa Bawaan ──
  Widget _buildFastingTypeCard({
    required FastingType type,
    required String title,
    required String subtitle,
  }) {
    final isSelected = (!_isCustomMode && _selectedType == type && _selectedApiPuasaName == null);

    return InkWell(
      onTap: () {
        setState(() {
          _isCustomMode = false;
          _selectedType = type;
          _selectedApiPuasaName = null;
          _applyDefaultDatesForType(type);
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFF518427) : const Color(0xFFE2E8F0),
            width: isSelected ? 1.5 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            _buildRadioIndicator(isSelected),
          ],
        ),
      ),
    );
  }

  // ── Card Pilihan Puasa Dinamis (Sunnah Kalender Islam) ──
  Widget _buildApiFastingTypeCard({
    required String name,
    required String subtitle,
  }) {
    final isSelected = (!_isCustomMode && _selectedApiPuasaName == name);

    return InkWell(
      onTap: () {
        setState(() {
          _isCustomMode = false;
          _selectedType = FastingType.custom;
          _selectedApiPuasaName = name;
          _applyApiPuasaDates(name);
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0FDF4) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFF518427) : const Color(0xFFE2E8F0),
            width: isSelected ? 1.5 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      color: Colors.grey.shade600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            _buildRadioIndicator(isSelected),
          ],
        ),
      ),
    );
  }

  // ── Card Pilihan Puasa Custom ──
  Widget _buildCustomFastingToggleCard() {
    return InkWell(
      onTap: () {
        setState(() {
          _isCustomMode = true;
          _selectedApiPuasaName = null;
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: _isCustomMode ? const Color(0xFFF0FDF4) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _isCustomMode ? const Color(0xFF518427) : const Color(0xFFE2E8F0),
            width: _isCustomMode ? 1.5 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _isCustomMode ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.edit_note_rounded,
                color: _isCustomMode ? const Color(0xFF518427) : Colors.grey.shade600,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Puasa Custom / Tambah Puasa Sendiri',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Qadha Ramadan, Puasa Nazar, atau niat target pribadi',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            _buildRadioIndicator(_isCustomMode),
          ],
        ),
      ),
    );
  }

  // ── Form Input Puasa Custom ──
  Widget _buildCustomFastingForm() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFBBF7D0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.tune_rounded, size: 16, color: Color(0xFF518427)),
                const SizedBox(width: 6),
                Text(
                  'Form Puasa Custom',
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E3710),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 1. Nama Puasa
            Text(
              'Nama Puasa *',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF334155),
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _customNameController,
              style: GoogleFonts.inter(fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Misal: Puasa Qadha Ramadan, Puasa Nazar',
                hintStyle: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade400),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF518427), width: 1.5),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // 2. Keterangan (Opsional)
            Text(
              'Keterangan / Catatan (Opsional)',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF334155),
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _customNotesController,
              maxLines: 2,
              style: GoogleFonts.inter(fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Misal: Mengganti puasa Ramadan yang tertinggal tahun lalu',
                hintStyle: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade400),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF518427), width: 1.5),
                ),
              ),
            ),

            const SizedBox(height: 10),

            // Info Target
            Row(
              children: [
                const Icon(Icons.info_outline_rounded, size: 14, color: Color(0xFF518427)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Pilih satu atau beberapa tanggal di kalender target di bawah untuk menentukan jadwal.',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: const Color(0xFF518427),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Grid Pemilihan Tanggal Kalender ──
  Widget _buildSelectionGrid() {
    final year = _currentMonth.year;
    final month = _currentMonth.month;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final firstWeekday = DateTime(year, month, 1).weekday % 7;
    final totalSlots = ((firstWeekday + daysInMonth + 6) ~/ 7) * 7;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        childAspectRatio: 0.88,
      ),
      itemCount: totalSlots,
      itemBuilder: (ctx, slotIdx) {
        final dayNum = slotIdx - firstWeekday + 1;
        if (dayNum < 1 || dayNum > daysInMonth) {
          return const SizedBox.shrink();
        }

        final date = DateTime(year, month, dayNum);
        final isSelected = _selectedDates.any((d) => _isSameDay(d, date));
        final apiInfo = _getApiInfoForDate(date);
        final isApiRecommended = apiInfo != null && apiInfo.puasa.isNotEmpty;
        final hijri = HijriHelper.fromGregorian(date);

        Color? bgColor;
        Color textColor = const Color(0xFF334155);
        Border? border;

        if (isSelected) {
          bgColor = const Color(0xFF518427);
          textColor = Colors.white;
        } else if (isApiRecommended) {
          bgColor = const Color(0xFFFEF9C3);
          textColor = const Color(0xFF854D0E);
          border = Border.all(color: const Color(0xFFFACC15), width: 1.2);
        }

        return InkWell(
          onTap: () => _toggleDateSelection(date),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            margin: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              color: bgColor ?? Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: border,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$dayNum',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: (isSelected || isApiRecommended) ? FontWeight.w800 : FontWeight.w500,
                    color: textColor,
                  ),
                ),
                Text(
                  '${hijri.day}',
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.8)
                        : (isApiRecommended ? const Color(0xFFA16207) : Colors.grey.shade500),
                  ),
                ),
                if (isApiRecommended && !isSelected) ...[
                  const SizedBox(height: 2),
                  Container(
                    width: 4,
                    height: 4,
                    decoration: const BoxDecoration(
                      color: Color(0xFFCA8A04),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRadioIndicator(bool isSelected, {Color activeColor = const Color(0xFF518427)}) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? activeColor : Colors.grey.shade300,
          width: 2,
        ),
      ),
      child: isSelected
          ? Center(
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: activeColor,
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildLegendItem(Color color, String label, {bool isBorder = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: isBorder ? Border.all(color: const Color(0xFFFACC15)) : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade600),
        ),
      ],
    );
  }
}

class _DayHeader extends StatelessWidget {
  final String label;
  const _DayHeader(this.label);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: Colors.grey.shade500,
          ),
        ),
      ),
    );
  }
}
