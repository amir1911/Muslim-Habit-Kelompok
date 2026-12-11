import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/widgets/custom_back_button.dart';
import '../../../models/ai_assistant_model.dart';
import '../../../providers/habit_provider.dart';
import '../providers/ai_chat_provider.dart';
import '../services/habit_focus_service.dart';

/// Halaman Pengaturan ChatBot (CompanionSettingsScreen)
class CompanionSettingsScreen extends StatefulWidget {
  const CompanionSettingsScreen({super.key});

  @override
  State<CompanionSettingsScreen> createState() => _CompanionSettingsScreenState();
}

class _CompanionSettingsScreenState extends State<CompanionSettingsScreen> {
  HabitFocusLockStatus? _lockStatus;
  bool _isLoadingStatus = true;

  String _selectedLanguage = 'Bahasa Indonesia';
  String _selectedTone = 'Ramah & Ceria';
  String _selectedVoice = 'Suara Lembut Lulu';

  static const String _keyLanguage = 'companion_pref_language';
  static const String _keyTone = 'companion_pref_tone';
  static const String _keyVoice = 'companion_pref_voice';

  @override
  void initState() {
    super.initState();
    _loadFocusLockStatus();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) {
        setState(() {
          _selectedLanguage = prefs.getString(_keyLanguage) ?? 'Bahasa Indonesia';
          _selectedTone = prefs.getString(_keyTone) ?? 'Ramah & Ceria';
          _selectedVoice = prefs.getString(_keyVoice) ?? 'Suara Lembut Lulu';
        });
      }
    } catch (_) {}
  }

  Future<void> _saveLanguage(String lang) async {
    setState(() => _selectedLanguage = lang);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyLanguage, lang);
    } catch (_) {}
  }

  Future<void> _saveTone(String tone) async {
    setState(() => _selectedTone = tone);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyTone, tone);
    } catch (_) {}
  }

  Future<void> _saveVoice(String voice) async {
    setState(() => _selectedVoice = voice);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyVoice, voice);
    } catch (_) {}
  }

  Future<void> _loadFocusLockStatus() async {
    final status = await HabitFocusService.getLockStatus();
    if (mounted) {
      setState(() {
        _lockStatus = status;
        _isLoadingStatus = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<HabitProvider>(
      builder: (context, habitProvider, _) {
        final companion = habitProvider.currentAssistant;
        return Scaffold(
          backgroundColor: const Color(0xFFF7F6EE),
          appBar: _buildAppBar(context),
          body: _buildBody(context, companion, habitProvider),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: const Color(0xFFF7F6EE),
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      leadingWidth: 56,
      leading: const Padding(
        padding: EdgeInsets.only(left: 10),
        child: CustomBackButton(isLightBackground: true),
      ),
      titleSpacing: 10,
      title: Text(
        'Pengaturan ChatBot',
        style: GoogleFonts.plusJakartaSans(
          color: const Color(0xFF2E5714),
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AIAssistantModel companion,
    HabitProvider habitProvider,
  ) {
    final status = _lockStatus;
    final canChange = status?.canChange ?? false;
    final remainingDays = status?.remainingDays ?? HabitFocusService.lockPeriodDays;

    final String focusSubtitle = _isLoadingStatus
        ? 'Memeriksa status periode fokus...'
        : (canChange
            ? 'Dapat diubah sekarang'
            : 'Fokus habit dapat diubah kembali dalam $remainingDays hari');

    final Color focusSubtitleColor = canChange
        ? const Color(0xFF518427)
        : const Color(0xFFBB6600);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),

          // ── SEKSI 1: PERSONALITY (Tentang Nunu & Ubah Fokus Habit) ──
          _buildSection(
            label: 'PERSONALITY',
            children: [
              _buildSettingsTile(
                icon: Icons.auto_fix_high_rounded,
                title: 'Tentang ${companion.name}',
                subtitle: companion.levelTitle,
                onTap: () => _showAboutDialog(context, companion, habitProvider),
              ),
              _buildDivider(),
              _buildSettingsTile(
                icon: Icons.track_changes_rounded,
                title: 'Ubah Fokus Habit',
                subtitle: focusSubtitle,
                subtitleColor: focusSubtitleColor,
                onTap: () => _handleFocusHabitTap(context, habitProvider),
              ),
            ],
          ),

          // ── SEKSI 2: BAHASA (Ubah Bahasa, Nada Bicara, Suara) ──
          _buildSection(
            label: 'BAHASA & SUARA',
            children: [
              _buildSettingsTile(
                icon: Icons.language_rounded,
                title: 'Ubah Bahasa Saya',
                subtitle: '$_selectedLanguage (Aktif)',
                onTap: () => _showLanguagePicker(context),
              ),
              _buildDivider(),
              _buildSettingsTile(
                icon: Icons.record_voice_over_rounded,
                title: 'Ubah Nada Bicara',
                subtitle: _selectedTone,
                onTap: () => _showTonePicker(context),
              ),
              _buildDivider(),
              _buildSettingsTile(
                icon: Icons.volume_up_rounded,
                title: 'Ubah Suara',
                subtitle: _selectedVoice,
                onTap: () => _showVoicePicker(context),
              ),
            ],
          ),

          // ── SEKSI 3: BANTUAN ──
          _buildSection(
            label: 'BANTUAN',
            children: [
              _buildSettingsTile(
                icon: Icons.help_outline_rounded,
                title: 'Bantuan',
                subtitle: 'Panduan penggunaan & kontak support',
                onTap: () => _showHelpDialog(context),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // ── TOMBOL HAPUS RIWAYAT PERCAKAPAN ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: OutlinedButton(
              onPressed: () => _confirmClearHistory(context),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFCC3333)),
                foregroundColor: const Color(0xFFCC3333),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'Hapus Riwayat Percakapan',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String label,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF75856B),
              letterSpacing: 1.1,
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Color? subtitleColor,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: const Color(0xFFEFF7E0),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: const Color(0xFF518427)),
      ),
      title: Text(
        title,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF1F2937),
        ),
      ),
      subtitle: subtitle != null
          ? Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                subtitle,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: subtitleColor ?? const Color(0xFF6B7280),
                ),
              ),
            )
          : null,
      trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF9CA3AF), size: 20),
    );
  }

  Widget _buildDivider() {
    return const Divider(
      height: 1,
      indent: 56,
      endIndent: 16,
      color: Color(0xFFF1F5F9),
    );
  }

  // ===========================================================================
  // LOGIKA PENGUNCIAN & PERUBAHAN FOKUS HABIT (1 BULAN)
  // ===========================================================================
  void _handleFocusHabitTap(BuildContext context, HabitProvider habitProvider) async {
    final status = _lockStatus;
    if (status == null) return;

    if (!status.canChange) {
      // Masih terkunci < 1 bulan: Tampilkan informasi sisa hari secara dinamis
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              const Icon(Icons.lock_clock_rounded, color: Color(0xFFBB6600)),
              const SizedBox(width: 8),
              Text(
                'Fokus Habit Terkunci',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFFEDD5)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, color: Color(0xFFC2410C), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Fokus habit dapat diubah kembali dalam ${status.remainingDays} hari.',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFC2410C),
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Untuk membangun kebiasaan yang istiqomah dan berdampak nyata, fokus habit dirancang untuk dijalani minimal selama 1 bulan penuh sebelum dapat diganti.',
                style: GoogleFonts.inter(fontSize: 12.5, color: const Color(0xFF4B5563), height: 1.4),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF518427),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text('Mengerti', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    } else {
      // Sudah >= 1 bulan: Buka pemilihan fokus habit baru
      _showChangeFocusModal(context, habitProvider);
    }
  }

  void _showChangeFocusModal(BuildContext context, HabitProvider habitProvider) {
    String selectedId = habitProvider.currentAssistant.id;
    final assistants = AIAssistantModel.assistants;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.85,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Ubah Fokus Habit',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF2E5714),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pilih karakter pendamping dan target habit baru untuk 1 bulan ke depan:',
                  style: GoogleFonts.inter(fontSize: 12.5, color: const Color(0xFF6B7280)),
                ),
                const SizedBox(height: 16),

                Expanded(
                  child: ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: assistants.length,
                    itemBuilder: (context, idx) {
                      final item = assistants[idx];
                      final isSelected = item.id.toLowerCase() == selectedId.toLowerCase();

                      return GestureDetector(
                        onTap: () {
                          setModalState(() => selectedId = item.id);
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFFEFF7E0) : const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected ? const Color(0xFF518427) : const Color(0xFFE5E7EB),
                              width: isSelected ? 1.8 : 1,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Image.asset(item.imagePath, width: 44, height: 44),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          item.name,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: const Color(0xFF1F2937),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF518427).withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            item.levelTitle,
                                            style: GoogleFonts.inter(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: const Color(0xFF518427),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item.description,
                                      style: GoogleFonts.inter(
                                        fontSize: 11.5,
                                        color: const Color(0xFF4B5563),
                                        height: 1.3,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Target: ${item.targets.join(", ")}',
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF2E5714),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                                color: isSelected ? const Color(0xFF518427) : Colors.grey,
                                size: 22,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      final success = await HabitFocusService.updateHabitFocus(selectedId);
                      if (success) {
                        await habitProvider.completeOnboarding(selectedId);
                        await _loadFocusLockStatus();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Fokus habit berhasil diperbarui! Periode 1 bulan dimulai.'),
                              backgroundColor: const Color(0xFF518427),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF518427),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      'Terapkan Fokus Habit Baru',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showAboutDialog(
    BuildContext context,
    AIAssistantModel companion,
    HabitProvider habitProvider,
  ) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
        title: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFEFF7E6),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF518427), width: 1.5),
              ),
              child: ClipOval(
                child: Image.asset(
                  companion.imagePath,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.pets_rounded,
                    color: Color(0xFF518427),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    companion.name,
                    style: GoogleFonts.plusJakartaSans(
                      color: const Color(0xFF2E5714),
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                  Text(
                    companion.levelTitle,
                    style: GoogleFonts.inter(
                      color: const Color(0xFF518427),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Deskripsi Karakter
            Text(
              companion.description,
              style: GoogleFonts.inter(
                fontSize: 13,
                height: 1.5,
                color: const Color(0xFF374151),
              ),
            ),
            const SizedBox(height: 14),

            // Informasi Statistik Sahabat & Ibadah
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F9F5),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2EAD8)),
              ),
              child: Column(
                children: [
                  _buildStatRow(
                    Icons.person_outline_rounded,
                    'Teman Belajar',
                    habitProvider.userName,
                  ),
                  const SizedBox(height: 6),
                  _buildStatRow(
                    Icons.military_tech_outlined,
                    'Level Pengguna',
                    'Level ${habitProvider.userLevel}',
                  ),
                  const SizedBox(height: 6),
                  _buildStatRow(
                    Icons.local_fire_department_rounded,
                    'Streak Ibadah',
                    '${habitProvider.streakCount} Hari 🔥',
                  ),
                  const SizedBox(height: 6),
                  _buildStatRow(
                    Icons.star_rounded,
                    'Poin Bintang',
                    '${habitProvider.userPoints} Bintang ⭐',
                  ),
                  const SizedBox(height: 6),
                  _buildStatRow(
                    Icons.task_alt_rounded,
                    'Habit Hari Ini',
                    '${habitProvider.todayCompletedHabitsCount} Selesai',
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Tutup',
              style: GoogleFonts.inter(
                color: const Color(0xFF518427),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: const Color(0xFF518427)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: const Color(0xFF6B7280),
            ),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1F2937),
          ),
        ),
      ],
    );
  }

  void _showLanguagePicker(BuildContext context) {
    final languages = [
      {'name': 'Bahasa Indonesia', 'desc': 'Respon santun & bersahabat berbahasa Indonesia', 'code': 'id'},
      {'name': 'English', 'desc': 'Bilingual assistance in natural English', 'code': 'en'},
      {'name': 'العربية (Arab)', 'desc': 'المساعد الذكي باللغة العربية الفصحى', 'code': 'ar'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Pilih Bahasa ChatBot',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF2E5714),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Sesuaikan bahasa respon yang digunakan oleh asisten cerdas.',
                style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280)),
              ),
              const SizedBox(height: 14),
              ...languages.map((l) {
                final isSelected = _selectedLanguage == l['name'];
                return InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    _saveLanguage(l['name']!);
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Bahasa respon diubah ke ${l['name']}'),
                        duration: const Duration(seconds: 1),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: const Color(0xFF518427),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFFEFF7E6) : const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? const Color(0xFF518427) : const Color(0xFFE5E7EB),
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l['name']!,
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: isSelected ? const Color(0xFF2E5714) : const Color(0xFF1F2937),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l['desc']!,
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  color: const Color(0xFF6B7280),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isSelected)
                          const Icon(Icons.check_circle_rounded, color: Color(0xFF518427), size: 22)
                        else
                          const Icon(Icons.radio_button_unchecked_rounded, color: Color(0xFFD1D5DB), size: 22),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    ),
  );
}

  void _showTonePicker(BuildContext context) {
    final tones = [
      {'name': 'Ramah & Ceria', 'desc': 'Akrab, hangat, ceria, dan penuh senyuman'},
      {'name': 'Sopan & Santun', 'desc': 'Santun, lembut, formal, dan sangat menghormati'},
      {'name': 'Bijak & Menenangkan', 'desc': 'Reflektif, menyertakan hikmah dan tadabbur'},
      {'name': 'Motivatif & Bersemangat', 'desc': 'Penuh energi, membakar semangat dan pantang menyerah'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Pilih Nada Bicara ChatBot',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF2E5714),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Tentukan gaya pembawaan komunikasi chatbot saat mendampingimu.',
                style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280)),
              ),
              const SizedBox(height: 14),
              ...tones.map((t) {
                final isSelected = _selectedTone == t['name'];
                return InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    _saveTone(t['name']!);
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Nada bicara diubah ke ${t['name']}'),
                        duration: const Duration(seconds: 1),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: const Color(0xFF518427),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFFEFF7E6) : const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? const Color(0xFF518427) : const Color(0xFFE5E7EB),
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t['name']!,
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: isSelected ? const Color(0xFF2E5714) : const Color(0xFF1F2937),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                t['desc']!,
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  color: const Color(0xFF6B7280),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isSelected)
                          const Icon(Icons.check_circle_rounded, color: Color(0xFF518427), size: 22)
                        else
                          const Icon(Icons.radio_button_unchecked_rounded, color: Color(0xFFD1D5DB), size: 22),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    ),
  );
}

  void _showVoicePicker(BuildContext context) {
    final voices = [
      {'name': 'Suara Lembut Lulu', 'desc': 'Karakter vokal ramah, lembut, dan menyejukkan hati'},
      {'name': 'Suara Ceria Lulu', 'desc': 'Karakter vokal riang, bersahabat, dan bersemangat'},
      {'name': 'Suara Hangat Nunu', 'desc': 'Karakter vokal remaja santai, tulus, dan suportif'},
      {'name': 'Suara Bijak Ustadz', 'desc': 'Karakter vokal teduh, berwibawa, dan tenang'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Pilih Suara Karakter',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF2E5714),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Dengarkan contoh suara dan pilih narator audio kesukaanmu.',
                style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF6B7280)),
              ),
              const SizedBox(height: 14),
              ...voices.map((v) {
                final isSelected = _selectedVoice == v['name'];
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFEFF7E6) : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? const Color(0xFF518427) : const Color(0xFFE5E7EB),
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Tombol Preview Suara
                      IconButton(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Memutar preview suara: "${v['name']}" 🔊'),
                              duration: const Duration(milliseconds: 1200),
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: const Color(0xFF2E5714),
                            ),
                          );
                        },
                        icon: const Icon(Icons.play_circle_filled_rounded, color: Color(0xFF518427), size: 30),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                      const SizedBox(width: 10),

                      // Deskripsi Suara
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            _saveVoice(v['name']!);
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Suara karakter diubah ke ${v['name']}'),
                                duration: const Duration(seconds: 1),
                                behavior: SnackBarBehavior.floating,
                                backgroundColor: const Color(0xFF518427),
                              ),
                            );
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                v['name']!,
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: isSelected ? const Color(0xFF2E5714) : const Color(0xFF1F2937),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                v['desc']!,
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  color: const Color(0xFF6B7280),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Status Pilihan Radio
                      InkWell(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          _saveVoice(v['name']!);
                          Navigator.pop(ctx);
                        },
                        child: Icon(
                          isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                          color: isSelected ? const Color(0xFF518427) : const Color(0xFFD1D5DB),
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    ),
  );
}

  void _showHelpDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(Icons.help_center_rounded, color: Color(0xFF518427), size: 26),
                  const SizedBox(width: 10),
                  Text(
                    'Panduan & Bantuan ChatBot',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF2E5714),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Fitur Utama ChatBot Muslim Habit:',
                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF1F2937)),
              ),
              const SizedBox(height: 6),
              _buildHelpBullet('Tanya Jawab Seputar Sholat & Fiqih Praktis.'),
              _buildHelpBullet('Bimbingan Dzikir Pagi, Petang, dan Doa Harian.'),
              _buildHelpBullet('Konsultasi Mempertahankan Kebiasaan Sunnah (Habit Tracker).'),
              _buildHelpBullet('Dukungan AI responsif didukung Gemini AI dan basis pengetahuan Islam terpercaya.'),
              const SizedBox(height: 12),
              Text(
                'Kendala Umum:',
                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF1F2937)),
              ),
              const SizedBox(height: 6),
              _buildHelpBullet('Jika respon terasa lambat, pastikan koneksi internet ponsel stabil.'),
              _buildHelpBullet('Riwayat percakapan dapat dibersihkan kapan saja tanpa mempengaruhi progress habit.'),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF7E6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.email_outlined, color: Color(0xFF518427), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pusat Bantuan Resmi:\nsupport@muslimhabit.id',
                        style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF2E5714), fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF518427),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text('Tutup Panduan', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHelpBullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(color: Color(0xFF518427), fontSize: 14, fontWeight: FontWeight.bold)),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(fontSize: 12.5, color: const Color(0xFF4B5563), height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmClearHistory(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Hapus Riwayat?', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800)),
        content: Text(
          'Seluruh riwayat percakapan akan dihapus dan tidak dapat dikembalikan.',
          style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF4B5563)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Batal', style: GoogleFonts.inter(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await context.read<AIChatProvider>().clearHistory();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Riwayat percakapan berhasil dibersihkan'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text('Hapus', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
