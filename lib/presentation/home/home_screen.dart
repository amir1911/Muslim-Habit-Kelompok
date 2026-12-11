import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../models/habit_item.dart';
import '../../providers/habit_provider.dart';
import '../../providers/prayer_time_provider.dart';
import '../../providers/quran_provider.dart';
import '../../providers/hadith_provider.dart';
import '../../providers/qibla_provider.dart';
import '../quran/quran_screen.dart';
import '../doa/doa_screen.dart';
import '../sholat/sholat_screen.dart';
import '../puasa/puasa_screen.dart';
import '../dzikir/dzikir_screen.dart';
import '../../providers/khatam_provider.dart';
import '../khatam/khatam_dashboard_screen.dart';
import '../khatam/khatam_reading_screen.dart';
import '../shell/main_navigation_shell.dart';
import '../../core/theme/home_time_theme.dart';
import '../../services/adzan_service.dart';
import '../../features/mascot/screens/mascot_hub_screen.dart';
import '../../features/ai_companion/screens/companion_hub_screen.dart';
import 'widgets/interactive_home_mascot.dart';
import '../../core/widgets/streak_badge.dart';
import '../../core/widgets/notification_bell_button.dart';
import '../../services/last_session_service.dart';
import '../quran/surah_detail_screen.dart';
import '../quran/hafalan_practice_screen.dart';
import '../../models/surah_item.dart';
import '../tasbih/tasbih_screen.dart';
import '../../models/quran_daily_recommendation.dart';
import '../../core/utils/hijri_helper.dart';

// ─────────────────────────────────────────────────────────────────────────────
// HOME SCREEN  (sesuai desain Figma)
// ─────────────────────────────────────────────────────────────────────────────
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final int _totalQuranPages = 604;
  int _quranPageReading = 1;
  final String _currentSurah = 'Al-Baqarah';
  late HomeTimeTheme _timeTheme;

  @override
  void initState() {
    super.initState();
    _timeTheme = HomeTimeTheme.fromDateTime(DateTime.now());
    // Mulai sensor kompas qibla & sinkronisasi habit dan streak terbaru
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<QiblaProvider>().determineLocationAndQibla();
        context.read<HabitProvider>().refreshTodayProgressAndStreak();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Perbarui tema waktu secara dinamis mengikuti waktu sekarang
    _timeTheme = HomeTimeTheme.fromDateTime(DateTime.now());

    final provider = context.watch<HabitProvider>();
    final prayerProvider = context.watch<PrayerTimeProvider>();
    final quranProvider = context.watch<QuranProvider>();
    final hadithProvider = context.watch<HadithProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF9F8F2),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── Top green header (greeting + stats + mascot + prayer + ayah) ──
          SliverToBoxAdapter(
            child: _buildGreenHeader(context, provider, prayerProvider, quranProvider),
          ),

          // ── White content area ──
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Banner Adzan Aktif (Bila Berkumandang) ──
                ListenableBuilder(
                  listenable: AdzanService(),
                  builder: (context, _) {
                    if (!AdzanService().isPlaying) return const SizedBox.shrink();
                    return Container(
                      margin: const EdgeInsets.only(bottom: 18),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF518427), Color(0xFF3D6318)],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF518427).withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.volume_up_rounded, color: Colors.white, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Adzan ${AdzanService().currentPrayerName ?? "Salat"} Berkumandang',
                                  style: GoogleFonts.inter(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Waktu salat telah tiba. Mari tunaikan ibadah.',
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: Colors.white.withValues(alpha: 0.85),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () => AdzanService().stopAdzan(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF518427),
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            child: Text(
                              'Hentikan',
                              style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                // Fitur-Fitur
                _buildSectionTitle('Fitur-Fitur'),
                const SizedBox(height: 12),
                _buildFeatureGrid(context),
                const SizedBox(height: 22),

                // Progres Habit
                _buildSectionTitle('Progres Habit'),
                const SizedBox(height: 12),
                _buildProgressCard(provider),
                const SizedBox(height: 22),

                // Al-Quran Reading Tracker
                _buildQuranTracker(),
                const SizedBox(height: 22),

                // Lanjutkan Sesi
                _buildSectionTitle('Lanjutkan Sesi'),
                const SizedBox(height: 12),
                _buildContinueCard(provider),
                const SizedBox(height: 14),

                // Rekomendasi Bacaan Al-Qur'an Hari Ini
                _buildDailyQuranRecommendationCard(context),
                const SizedBox(height: 14),

                // Hadis Harian
                _buildHadithCard(context, hadithProvider),
                const SizedBox(height: 24),
              ]),
            ),
          ),
        ],
      ),


    );
  }

  // ────────────── GREEN HEADER (Nature background + Standing Mascot) ──────────────
  Widget _buildGreenHeader(BuildContext context, HabitProvider provider, PrayerTimeProvider prayerProvider, QuranProvider quranProvider) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        image: DecorationImage(
          image: AssetImage(_timeTheme.backgroundImage),
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Greeting Row + streak/stars/bell ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Row(
                children: [
                  // Avatar
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Container(
                        color: const Color(0xFFE8F5E9),
                        child: const Icon(Icons.person_rounded, color: Color(0xFF4A7220), size: 24),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Name
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Assalamualaikum',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: _timeTheme.greetingColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          provider.userName,
                          style: GoogleFonts.balooTammudu2(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: _timeTheme.userNameColor,
                            height: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Streak badge (Terpadu & Konsisten dengan Icon Api Resmi)
                  StreakBadge(
                    streakOverride: provider.streakCount,
                    backgroundColor: _timeTheme.badgeBackgroundColor,
                    textColor: _timeTheme.badgeTextColor,
                    iconColor: const Color(0xFFFFB300),
                  ),
                  const SizedBox(width: 8),

                  // XP/Stars badge (Dinamis & Proporsional)
                  _headerStatBadge(
                    icon: const Icon(Icons.star_rounded, color: Color(0xFFFBBF24), size: 16),
                    value: '${provider.userPoints}',
                  ),
                  const SizedBox(width: 8),

                  // Bell Notifikasi Terpadu dengan Badge
                  NotificationBellButton(
                    backgroundColor: _timeTheme.bellBackgroundColor,
                    iconColor: _timeTheme.bellIconColor,
                  ),
                ],
              ),
            ),

            // ── Two Columns: (Left: Ayah + Prayer Card) & (Right: Speech + Mascot) ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Left column: Ayah card + Prayer widget
                  Expanded(
                    flex: 11,
                    child: Column(
                      children: [
                        // Ayah Card (live dari API MyQuran)
                        GestureDetector(
                          onTap: () => _showVerseDetailModal(context, quranProvider),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 400),
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: _timeTheme.ayahCardBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: _timeTheme.ayahCardBorder, width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: quranProvider.isLoading
                                ? SizedBox(
                                    height: 40,
                                    child: Center(
                                      child: SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: _timeTheme.ayahSurahColor,
                                        ),
                                      ),
                                    ),
                                  )
                                : Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        quranProvider.currentVerse.arabicText,
                                        style: GoogleFonts.amiri(
                                          fontSize: 13,
                                          color: _timeTheme.ayahTextColor,
                                          fontWeight: FontWeight.w700,
                                          height: 1.5,
                                        ),
                                        textAlign: TextAlign.right,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        quranProvider.currentVerse.translation,
                                        style: GoogleFonts.inter(
                                          fontSize: 9.5,
                                          color: _timeTheme.ayahTranslationColor,
                                          fontStyle: FontStyle.italic,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        quranProvider.currentVerse.reference,
                                        style: GoogleFonts.inter(
                                          fontSize: 8.5,
                                          color: _timeTheme.ayahSurahColor,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        textAlign: TextAlign.right,
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Next Prayer Widget
                        _buildPrayerWidget(context, prayerProvider),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Right column: Speech Bubble + Interactive Virtual Mascot
                  const Expanded(
                    flex: 9,
                    child: InteractiveHomeMascot(
                      height: 165,
                    ),
                  ),
                ],
              ),
            ),

            // Soft bottom transition to scaffold color
            Container(
              height: 14,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    _timeTheme.bottomFadeColor.withValues(alpha: 0.7),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpeechBubble(String text) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: _timeTheme.speechBubbleBg,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: _timeTheme.speechTextColor,
              height: 1.3,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 28),
          child: ClipPath(
            clipper: _SpeechArrowClipper(),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 12,
              height: 8,
              color: _timeTheme.speechBubbleBg,
            ),
          ),
        ),
      ],
    );
  }

  Widget _headerStatBadge({required Widget icon, required String value}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: _timeTheme.badgeBackgroundColor,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.15),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          icon,
          const SizedBox(width: 5),
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: _timeTheme.badgeTextColor,
              height: 1.0,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrayerWidget(BuildContext context, PrayerTimeProvider prayerProvider) {
    final prayer = prayerProvider.nextPrayer;
    final city = prayerProvider.currentCity;
    final isLoading = prayerProvider.isLoading;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SholatScreen()),
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _timeTheme.prayerGradient,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: _timeTheme.prayerTagBg,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'SELANJUTNYA',
                          style: GoogleFonts.inter(
                            fontSize: 7.5,
                            fontWeight: FontWeight.w800,
                            color: _timeTheme.prayerNextTextColor,
                            letterSpacing: 0.8,
                          ),
                        ),
                        if (isLoading) ...[
                          const SizedBox(width: 4),
                          SizedBox(
                            width: 7,
                            height: 7,
                            child: CircularProgressIndicator(strokeWidth: 1.5, color: _timeTheme.prayerNextTextColor),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    prayer['name'] ?? 'Sholat',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        prayer['time'] ?? '--:--',
                        style: GoogleFonts.balooTammudu2(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: _timeTheme.prayerTimeColor,
                          height: 1,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        'WIB',
                        style: GoogleFonts.inter(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.location_on_rounded, color: Colors.white70, size: 10),
                      const SizedBox(width: 2),
                      Text(
                        city,
                        style: GoogleFonts.inter(
                          fontSize: 9,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── Mini Qibla Compass (live sensor, menggunakan kiblat.png) ──
            Consumer<QiblaProvider>(
              builder: (ctx, qibla, _) {
                final angle = qibla.relativeAngle; // derajat arah kiblat relatif
                final isAligned = qibla.isFacingQibla;
                final borderColor = isAligned
                    ? const Color(0xFF4CAF50)
                    : _timeTheme.prayerCompassBorder;
                final bgColor = isAligned
                    ? const Color(0xFF2E7D32)
                    : _timeTheme.prayerCompassBg;

                return GestureDetector(
                  onTap: () => _showQiblaCompassModal(context),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: bgColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: borderColor, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: angle * math.pi / 180),
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOut,
                          builder: (ctx, radians, _) {
                            return Transform.rotate(
                              angle: radians,
                              child: Image.asset(
                                'assets/icon/kiblat.png',
                                fit: BoxFit.contain,
                                // Tint putih saat menghadap kiblat, default warna asli
                                color: isAligned ? Colors.white : null,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ────────────── FEATURE GRID (5 KARTU SEJAJAR HORIZONTAL) ──────────────
  Widget _buildFeatureGrid(BuildContext context) {
    final features = [
      {
        'label': 'Sholat',
        'asset': 'assets/icon/shalat.png',
        'icon': Icons.mosque_outlined,
        'onTap': () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SholatScreen()),
        ),
      },
      {
        'label': 'Al-Qur\'an',
        'asset': 'assets/icon/Vector.png',
        'icon': Icons.menu_book_rounded,
        'onTap': () {
          if (!MainNavigationShell.switchToTab(context, 2)) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const QuranScreen()),
            );
          }
        },
      },
      {
        'label': 'Dzikir',
        'asset': 'assets/icon/Image (Dzikir).png',
        'icon': Icons.spa_rounded,
        'onTap': () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const DzikirScreen()),
        ),
      },
      {
        'label': 'Doa',
        'asset': 'assets/icon/Image (Doa).png',
        'icon': Icons.volunteer_activism_rounded,
        'onTap': () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const DoaScreen()),
        ),
      },
      {
        'label': 'Puasa',
        'asset': 'assets/icon/Image (Malam).png',
        'icon': Icons.nightlight_round,
        'onTap': () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PuasaScreen()),
        ),
      },
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: features.map((f) {
        return Expanded(
          child: _buildFeatureItem(
            label: f['label'] as String,
            icon: f['icon'] as IconData?,
            asset: f['asset'] as String?,
            onTap: f['onTap'] as VoidCallback?,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildFeatureItem({
    required String label,
    IconData? icon,
    String? asset,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap ?? () {},
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFF518427),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF518427).withValues(alpha: 0.28),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: asset != null
                  ? Image.asset(
                      asset,
                      width: 32,
                      height: 32,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) =>
                          Icon(icon ?? Icons.help_outline, color: Colors.white, size: 30),
                    )
                  : Icon(icon ?? Icons.circle, color: Colors.white, size: 30),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF2D3C21),
            ),
          ),
        ],
      ),
    );
  }

  // ────────────── PROGRESS CARD ──────────────
  Widget _buildProgressCard(HabitProvider provider) {
    final progress = provider.fiveCategoriesProgressFraction;
    final status = provider.todayCategoriesStatus;

    // 5 Kategori Habit Utama: Shalat, Al-Qur'an, Doa, Dzikir, (Puasa jika dijadwalkan hari ini)
    final displayHabits = [
      {'label': 'Shalat', 'done': status['Shalat'] ?? false},
      {'label': 'Al-Qur\'an', 'done': status['Al-Qur\'an'] ?? false},
      {'label': 'Doa', 'done': status['Doa'] ?? false},
      {'label': 'Dzikir', 'done': status['Dzikir'] ?? false},
      if (provider.isPuasaScheduledToday || (status['Puasa'] == true))
        {'label': 'Puasa', 'done': status['Puasa'] ?? false},
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF7E0),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFCDE8A0), width: 1),
      ),
      child: Row(
        children: [
          // Circular progress
          CustomPaint(
            size: const Size(88, 88),
            painter: _CircleProgressPainter(progress: progress),
            child: SizedBox(
              width: 88,
              height: 88,
              child: Center(
                child: Text(
                  '${(progress * 100).round()}%',
                  style: GoogleFonts.balooTammudu2(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF2D3C21),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),

          // Habit list
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: displayHabits.map((h) {
                final done = h['done'] as bool;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: done ? const Color(0xFF518427) : Colors.white,
                          border: Border.all(
                            color: done ? const Color(0xFF518427) : const Color(0xFFB0C09A),
                            width: 1.5,
                          ),
                        ),
                        child: done
                            ? const Icon(Icons.check, size: 9, color: Colors.white)
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        h['label'] as String,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: done
                              ? const Color(0xFF2D3C21)
                              : const Color(0xFF5E6B52),
                          decoration: done ? TextDecoration.none : null,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ────────────── QURAN TRACKER ──────────────
  Widget _buildQuranTracker() {
    final khatamProv = context.watch<KhatamProvider>();
    final hasKhatam = khatamProv.hasActivePlan;
    final plan = khatamProv.activePlan;

    final title = hasKhatam ? 'Juz ${plan?.currentJuz} (Mode Khatam)' : _currentSurah;
    final subtitle = hasKhatam
        ? 'Progres ${(plan?.progressPercentage ?? 0).round()}% • Target ${plan?.dailyJuzTarget ?? 1} Juz/hari'
        : 'Halaman $_quranPageReading dari $_totalQuranPages';
    final progressVal = hasKhatam
        ? ((plan?.progressPercentage ?? 0.0) / 100.0).clamp(0.0, 1.0)
        : (_quranPageReading / _totalQuranPages).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8EEE0), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.balooTammudu2(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF2D3C21),
                      ),
                    ),
                    Text(
                      subtitle,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: const Color(0xFF5E6B52),
                      ),
                    ),
                  ],
                ),
              ),

              // Lanjut button
              ElevatedButton(
                onPressed: () {
                  if (hasKhatam && plan != null) {
                    khatamProv.loadAyahsForJuz(plan.currentJuz);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => KhatamReadingScreen(juzNumber: plan.currentJuz),
                      ),
                    );
                  } else {
                    if (!MainNavigationShell.switchToTab(context, 2)) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const QuranScreen()),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF518427),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size(80, 36),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'Lanjut',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progressVal,
              backgroundColor: const Color(0xFFE8EEE0),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF518427)),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  // ────────────── CONTINUE CARD (LANJUTKAN SESI AKTIF TERAKHIR) ──────────────
  Widget _buildContinueCard(HabitProvider provider) {
    return FutureBuilder<LastSessionData?>(
      future: LastSessionService.getLastSession(),
      builder: (context, snapshot) {
        final session = snapshot.data ?? LastSessionService.cachedSession;

        if (session == null) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE8EEE0), width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF7E0),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.auto_stories_rounded,
                    color: Color(0xFF518427),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Belum Ada Sesi Tersimpan',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF2D3C21),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Mulai baca Al-Qur\'an atau hafalan untuk melanjutkan sesi.',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (!MainNavigationShell.switchToTab(context, 2)) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const QuranScreen()),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF518427),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'Mulai',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        // Tentukan Icon & Action Sesuai Tipe Sesi
        IconData sessionIcon = Icons.menu_book_rounded;
        String badgeText = 'Al-Qur\'an';

        switch (session.type) {
          case SessionType.hafalan:
            sessionIcon = Icons.psychology_rounded;
            badgeText = 'Hafalan';
            break;
          case SessionType.dzikir:
            sessionIcon = Icons.spa_rounded;
            badgeText = 'Dzikir';
            break;
          case SessionType.doa:
            sessionIcon = Icons.volunteer_activism_rounded;
            badgeText = 'Doa';
            break;
          case SessionType.sholat:
            sessionIcon = Icons.mosque_rounded;
            badgeText = 'Sholat';
            break;
          case SessionType.quran:
          default:
            sessionIcon = Icons.menu_book_rounded;
            badgeText = 'Al-Qur\'an';
            break;
        }

        void handleContinue() {
          switch (session.type) {
            case SessionType.quran:
              final surahNum = session.surahNumber ?? 2;
              final surahNm = session.surahName ?? 'Al-Baqarah';
              final ayahNum = session.ayahNumber ?? 1;

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SurahDetailScreen(
                    surah: SurahItem(
                      number: surahNum,
                      nameLatin: surahNm,
                      nameArabic: '',
                      nameId: surahNm,
                      translation: '',
                      numberOfAyahs: 286,
                      revelation: 'Madaniyah',
                    ),
                    initialAyah: ayahNum,
                  ),
                ),
              );
              break;

            case SessionType.hafalan:
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HafalanPracticeScreen(
                    initialSurahNumber: session.surahNumber ?? 1,
                    initialAyahNumber: session.ayahNumber ?? 1,
                  ),
                ),
              );
              break;

            case SessionType.dzikir:
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DzikirScreen()),
              );
              break;

            case SessionType.doa:
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DoaScreen()),
              );
              break;

            case SessionType.sholat:
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SholatScreen()),
              );
              break;
          }
        }

        return GestureDetector(
          onTap: handleContinue,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE8EEE0), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                // Icon Sesi
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF7E0),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(sessionIcon, color: const Color(0xFF518427), size: 24),
                ),
                const SizedBox(width: 12),

                // Info Sesi
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF518427).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              badgeText,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF518427),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              session.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF2D3C21),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        session.subtitle,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                      if (session.progress > 0) ...[
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: session.progress.clamp(0.0, 1.0),
                            backgroundColor: const Color(0xFFE5E7EB),
                            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF518427)),
                            minHeight: 4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Tombol Lanjutkan Sesi
                ElevatedButton(
                  onPressed: handleContinue,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF518427),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Lanjutkan',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_forward_rounded, size: 14),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _infoChip({required IconData icon, required String text}) {
    return Row(
      children: [
        Icon(icon, size: 12, color: const Color(0xFF5E6B52)),
        const SizedBox(width: 3),
        Text(
          text,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF5E6B52),
          ),
        ),
      ],
    );
  }

  // ────────────── REKOMENDASI BACAAN AL-QUR'AN HARI INI ──────────────
  Widget _buildDailyQuranRecommendationCard(BuildContext context) {
    final now = DateTime.now();
    final rec = QuranDailyRecommendation.getForDate(now);
    final dayName = HijriHelper.getDayNameIndonesian(now);
    final monthName = HijriHelper.getMonthNameIndonesian(now.month);
    final fullDateStr = '$dayName, ${now.day} $monthName ${now.year}';
    final isFriday = now.weekday == DateTime.friday;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isFriday ? const Color(0xFFFDE68A) : const Color(0xFFE8EEE0),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Ikon vector.png dalam rounded badge, Judul, Tanggal, & Badge Hari
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isFriday ? const Color(0xFFFEF3C7) : const Color(0xFFEFF7E0),
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.all(7),
                child: Image.asset(
                  'assets/icon/vector.png',
                  width: 22,
                  height: 22,
                  color: isFriday ? const Color(0xFF92400E) : const Color(0xFF518427),
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Icon(
                    Icons.auto_stories_rounded,
                    size: 18,
                    color: isFriday ? const Color(0xFF92400E) : const Color(0xFF518427),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rekomendasi Bacaan Hari Ini',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1E3710),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      fullDateStr,
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                decoration: BoxDecoration(
                  color: isFriday ? const Color(0xFFFEF3C7) : const Color(0xFFEFF7E0),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isFriday ? const Color(0xFFFCD34D) : const Color(0xFFD4E5CC),
                  ),
                ),
                child: Text(
                  isFriday ? 'Jumat Berkah' : rec.dayName,
                  style: GoogleFonts.inter(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: isFriday ? const Color(0xFF92400E) : const Color(0xFF3B6114),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),

          // Detail Surah: Nomor Surah Lingkar, Nama Surah, Terjemahan, Ayat
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAF6),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE8EFE3)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 36,
                  height: 36,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.asset(
                        'assets/icon/lingkar nomor.png',
                        width: 36,
                        height: 36,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF7E0),
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFF518427)),
                          ),
                        ),
                      ),
                      Text(
                        '${rec.surahNumber}',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Surah ${rec.surahName}',
                        style: GoogleFonts.inter(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        '${rec.surahTranslation} • ${rec.totalVerses} Ayat',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF518427),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Deskripsi Singkat Keutamaan
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAF6),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE8EFE3)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.format_quote_rounded,
                  size: 14,
                  color: Color(0xFF518427),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    rec.keutamaan,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                      color: const Color(0xFF334155),
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Tombol "Baca Sekarang"
          SizedBox(
            width: double.infinity,
            height: 42,
            child: ElevatedButton(
              onPressed: () {
                final quranProv = context.read<QuranProvider>();
                final surahItem = quranProv.surahList.firstWhere(
                  (s) => s.number == rec.surahNumber,
                  orElse: () => SurahItem(
                    number: rec.surahNumber,
                    nameLatin: rec.surahName,
                    nameArabic: '',
                    nameId: rec.surahName,
                    translation: rec.surahTranslation,
                    numberOfAyahs: rec.totalVerses,
                    revelation: rec.surahNumber == 55 || rec.surahNumber == 2 ? 'Madaniyah' : 'Makkiyah',
                  ),
                );
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SurahDetailScreen(
                      surah: surahItem,
                      initialAyah: 1,
                    ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF518427),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Icon(Icons.menu_book_rounded, color: Colors.white, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'Baca Sekarang',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ────────────── HADITH CARD (live dari API MyQuran) ──────────────
  Widget _buildHadithCard(BuildContext context, HadithProvider hadithProvider) {
    final hadith = hadithProvider.currentHadith;
    final isLoading = hadithProvider.isLoading;

    return GestureDetector(
      onTap: () => _showHadithDetailModal(context, hadithProvider),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE8EEE0), width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: isLoading
            ? const SizedBox(
                height: 60,
                child: Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF518427),
                  ),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF7E0),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.auto_stories_rounded,
                              size: 15,
                              color: Color(0xFF518427),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            'Hadis Harian',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1E3710),
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF7E0),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          hadith.grade,
                          style: GoogleFonts.inter(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF3B6114),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    hadith.translation.isNotEmpty
                        ? hadith.translation
                        : '"${hadith.arabicText}"',
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      fontStyle: FontStyle.italic,
                      color: const Color(0xFF2D3C21),
                      height: 1.55,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    hadith.takhrij,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF518427),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Ketuk untuk lihat selengkapnya',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      color: Colors.grey[400],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // ────────────── SECTION TITLE ──────────────
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.balooTammudu2(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: const Color(0xFF2D3C21),
      ),
    );
  }

  // ────────────── PRAYER MODAL & DIALOG ──────────────
  void _showPrayerScheduleModal(BuildContext context, PrayerTimeProvider prayerProvider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Consumer<PrayerTimeProvider>(
          builder: (context, provider, _) {
            final schedule = provider.schedule;
            final nextPrayer = provider.nextPrayer;
            final times = [
              {'name': 'Imsak', 'time': schedule.imsak, 'icon': Icons.nightlight_round},
              {'name': 'Subuh', 'time': schedule.subuh, 'icon': Icons.wb_twilight_rounded},
              {'name': 'Terbit', 'time': schedule.terbit, 'icon': Icons.wb_sunny_outlined},
              {'name': 'Dhuha', 'time': schedule.dhuha, 'icon': Icons.wb_sunny_rounded},
              {'name': 'Dzuhur', 'time': schedule.dzuhur, 'icon': Icons.wb_sunny_rounded},
              {'name': 'Ashar', 'time': schedule.ashar, 'icon': Icons.wb_cloudy_rounded},
              {'name': 'Maghrib', 'time': schedule.maghrib, 'icon': Icons.wb_twilight_rounded},
              {'name': 'Isya', 'time': schedule.isya, 'icon': Icons.bedtime_rounded},
            ];

            return Container(
              decoration: const BoxDecoration(
                color: Color(0xFFFAF9F5),
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Drag handle
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.black12,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Header
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: const Color(0xFF518427),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.mosque_rounded, color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Jadwal Sholat Hari Ini',
                              style: GoogleFonts.balooTammudu2(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF2D3C21),
                                height: 1.1,
                              ),
                            ),
                            Text(
                              schedule.date.isNotEmpty ? schedule.date : 'Bimas Islam Kemenag RI',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded, color: Colors.black54),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // City selector chip & Refresh
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => _showChangeCityDialog(context, provider),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF7E0),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFCDE8A0)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.location_on_rounded, size: 14, color: Color(0xFF518427)),
                              const SizedBox(width: 4),
                              Text(
                                provider.currentCity,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF2D3C21),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.edit_rounded, size: 12, color: Color(0xFF518427)),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Perbarui Jadwal',
                        onPressed: provider.isLoading ? null : () => provider.loadTodayPrayer(),
                        icon: provider.isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF518427)),
                              )
                            : const Icon(Icons.refresh_rounded, size: 20, color: Color(0xFF518427)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Prayer list cards
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: times.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final item = times[i];
                        final name = item['name'] as String;
                        final time = item['time'] as String;
                        final icon = item['icon'] as IconData;
                        final isNext = name.toLowerCase() == (nextPrayer['name'] ?? '').toLowerCase();

                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isNext ? const Color(0xFFEAF5D8) : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isNext ? const Color(0xFF518427) : const Color(0xFFE5EAD8),
                              width: isNext ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                icon,
                                size: 18,
                                color: isNext ? const Color(0xFF518427) : Colors.grey[600],
                              ),
                              const SizedBox(width: 12),
                              Text(
                                name,
                                style: GoogleFonts.inter(
                                  fontSize: 13.5,
                                  fontWeight: isNext ? FontWeight.w700 : FontWeight.w600,
                                  color: isNext ? const Color(0xFF1E3710) : const Color(0xFF333333),
                                ),
                              ),
                              if (isNext) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF518427),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'Berikutnya',
                                    style: GoogleFonts.inter(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                              const Spacer(),
                              Text(
                                '$time WIB',
                                style: GoogleFonts.balooTammudu2(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: isNext ? const Color(0xFF518427) : const Color(0xFF2D3C21),
                                  height: 1.1,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Footer
                  Center(
                    child: Text(
                      'Sumber: Bimas Islam Kemenag RI via API MyQuran v3',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        color: Colors.grey[500],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showChangeCityDialog(BuildContext context, PrayerTimeProvider provider) {
    final controller = TextEditingController(text: provider.currentCity);

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Ubah Lokasi Kota',
            style: GoogleFonts.balooTammudu2(fontWeight: FontWeight.w700),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Masukkan nama kota/kabupaten di Indonesia:',
                style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[700]),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Contoh: Palembang, Jakarta, Surabaya',
                  prefixIcon: const Icon(Icons.location_city_rounded, color: Color(0xFF518427)),
                  filled: true,
                  fillColor: const Color(0xFFEFF7E0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text('Batal', style: GoogleFonts.inter(color: Colors.grey[600])),
            ),
            ElevatedButton(
              onPressed: () {
                final newCity = controller.text.trim();
                if (newCity.isNotEmpty) {
                  provider.changeCity(newCity);
                }
                Navigator.pop(dialogCtx);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF518427),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text('Simpan', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600)),
            ),
          ],
        );
      },
    );
  }

  // ────────────── QURAN VERSE DETAIL MODAL ──────────────
  void _showVerseDetailModal(BuildContext context, QuranProvider quranProvider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Consumer<QuranProvider>(
          builder: (ctx, qProv, _) {
            final verse = qProv.currentVerse;
            return Container(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              decoration: const BoxDecoration(
                color: Color(0xFFF9F8F2),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
                  const SizedBox(height: 16),
                  // Header
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF3D6B1C), Color(0xFF518427)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.menu_book_rounded, color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                verse.surahName,
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                verse.reference,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: Colors.white.withValues(alpha: 0.8),
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            quranProvider.loadRandomVerse();
                          },
                          style: TextButton.styleFrom(
                            backgroundColor: Colors.white.withValues(alpha: 0.15),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          ),
                          child: Text(
                            '🔀 Acak',
                            style: GoogleFonts.inter(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Arabic text
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE8EEE0)),
                    ),
                    child: qProv.isLoading
                        ? const Center(child: CircularProgressIndicator(color: Color(0xFF518427), strokeWidth: 2))
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                verse.arabicText,
                                style: GoogleFonts.amiri(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF1E3710),
                                  height: 1.8,
                                ),
                                textAlign: TextAlign.right,
                              ),
                              const Divider(height: 20, color: Color(0xFFE8EEE0)),
                              Text(
                                verse.translation,
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontStyle: FontStyle.italic,
                                  color: const Color(0xFF2D3C21),
                                  height: 1.6,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ────────────── HADITH DETAIL MODAL ──────────────
  void _showHadithDetailModal(BuildContext context, HadithProvider hadithProvider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Consumer<HadithProvider>(
          builder: (ctx, hProv, _) {
            final hadith = hProv.currentHadith;
            final maxHeight = MediaQuery.of(ctx).size.height * 0.88;

            return Container(
              constraints: BoxConstraints(maxHeight: maxHeight),
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              decoration: const BoxDecoration(
                color: Color(0xFFF9F8F2),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Header bar (tetap di atas)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF2D5A0E), Color(0xFF4A7220)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.format_quote_rounded, color: Colors.white, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Hadis Harian',
                                  style: GoogleFonts.inter(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  hadith.takhrij,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: Colors.white.withValues(alpha: 0.8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              hadith.grade,
                              style: GoogleFonts.inter(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Content (dapat di-scroll jika panjang)
                    Flexible(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE8EEE0)),
                          ),
                          child: hProv.isLoading
                              ? const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(24),
                                    child: CircularProgressIndicator(color: Color(0xFF518427), strokeWidth: 2),
                                  ),
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    if (hadith.arabicText.isNotEmpty)
                                      Text(
                                        hadith.arabicText,
                                        style: GoogleFonts.amiri(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF1E3710),
                                          height: 1.8,
                                        ),
                                        textAlign: TextAlign.right,
                                      ),
                                    if (hadith.arabicText.isNotEmpty)
                                      const Divider(height: 24, color: Color(0xFFE8EEE0)),
                                    Text(
                                      hadith.translation.isNotEmpty ? hadith.translation : hadith.arabicText,
                                      style: GoogleFonts.inter(
                                        fontSize: 14,
                                        fontStyle: FontStyle.italic,
                                        color: const Color(0xFF2D3C21),
                                        height: 1.65,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Refresh button
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            hadithProvider.loadRandomHadith();
                          },
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: Text('Hadis Lain', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF518427),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ────────────── QIBLA COMPASS MODAL ──────────────
  void _showQiblaCompassModal(BuildContext context) {
    // Muat lokasi & arah kiblat saat modal dibuka
    final qiblaProv = context.read<QiblaProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      qiblaProv.determineLocationAndQibla();
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Consumer<QiblaProvider>(
          builder: (ctx, qibla, _) {
            final double heading = qibla.deviceHeading ?? 0.0;
            final double qiblaAngle = qibla.qiblaDirection;
            final double relativeDiff = qibla.relativeAngle;
            final bool isAligned = qibla.isFacingQibla;
            final bool hasSensor = qibla.hasCompassSensor;

            return Container(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              decoration: const BoxDecoration(
                color: Color(0xFFF9F8F2),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Header Gradient
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isAligned
                              ? [const Color(0xFF2E7D32), const Color(0xFF4CAF50)]
                              : [const Color(0xFF234410), const Color(0xFF4A7220)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          if (isAligned)
                            BoxShadow(
                              color: const Color(0xFF4CAF50).withValues(alpha: 0.4),
                              blurRadius: 12,
                              spreadRadius: 2,
                            ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(9),
                              child: Image.asset(
                                'assets/icon/kiblat.png',
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isAligned ? 'Tepat Menghadap Kiblat! 🕋' : 'Petunjuk Arah Kiblat',
                                  style: GoogleFonts.inter(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  qibla.qiblaInfo.cityName.isNotEmpty
                                      ? 'Lokasi: ${qibla.qiblaInfo.cityName}'
                                      : 'Sudut Kiblat: ${qiblaAngle.toStringAsFixed(1)}° dari Utara',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: Colors.white.withValues(alpha: 0.85),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: qibla.isLoading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.my_location_rounded, color: Colors.white),
                            onPressed: qibla.isLoading
                                ? null
                                : () => qibla.determineLocationAndQibla(),
                          ),
                        ],
                      ),
                    ),

                    if (qibla.errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.orange.shade200),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.info_outline_rounded, color: Colors.orange.shade800, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  qibla.errorMessage!,
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: Colors.orange.shade900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    const SizedBox(height: 20),

                    // COMPASS CONTAINER
                    Center(
                      child: SizedBox(
                        width: 270,
                        height: 270,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // 1. Dial Kompas Luar (Berputar mengikuti arah kompas device)
                            Transform.rotate(
                              angle: hasSensor ? -heading * (math.pi / 180) : 0,
                              child: Container(
                                width: 260,
                                height: 260,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                  border: Border.all(
                                    color: isAligned ? const Color(0xFF4CAF50) : const Color(0xFFE8EEE0),
                                    width: isAligned ? 3 : 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.06),
                                      blurRadius: 16,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: CustomPaint(
                                  painter: _CompassDialPainter(),
                                ),
                              ),
                            ),

                            // 2. Jarum Kiblat (Menunjuk ke Ka'bah)
                            // Jika ada sensor, arah needle relatif terhadap device: relativeDiff
                            // Jika tidak ada sensor, tampilkan needle pada sudut qiblaAngle dari dial
                            Transform.rotate(
                              angle: (hasSensor ? relativeDiff : qiblaAngle) * (math.pi / 180),
                              child: SizedBox(
                                width: 230,
                                height: 230,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    // Pointer Icon (Ka'bah / Arrow)
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: isAligned ? const Color(0xFF2E7D32) : const Color(0xFF518427),
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.2),
                                            blurRadius: 6,
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.navigation_rounded,
                                        color: Colors.white,
                                        size: 24,
                                      ),
                                    ),
                                    Container(
                                      width: 3,
                                      height: 55,
                                      decoration: BoxDecoration(
                                        color: isAligned ? const Color(0xFF2E7D32) : const Color(0xFF518427),
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                    const Spacer(),
                                  ],
                                ),
                              ),
                            ),

                            // 3. Center Emblem (Ka'bah icon)
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                color: isAligned ? const Color(0xFFE8F5E9) : const Color(0xFFEFF7E0),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isAligned ? const Color(0xFF2E7D32) : const Color(0xFF518427),
                                  width: 2,
                                ),
                              ),
                              child: Center(
                                child: Image.asset(
                                  'assets/icon/kiblat.png',
                                  width: 26,
                                  height: 26,
                                  color: isAligned ? const Color(0xFF2E7D32) : const Color(0xFF518427),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // STATUS & DEGREE CARDS
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: const Color(0xFFE8EEE0)),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    'Arah Kiblat',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${qiblaAngle.toStringAsFixed(1)}°',
                                    style: GoogleFonts.balooTammudu2(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF234410),
                                      height: 1.1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: const Color(0xFFE8EEE0)),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    'Arah Kompas',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    hasSensor
                                        ? '${heading.toStringAsFixed(0)}°'
                                        : 'Tanpa Sensor',
                                    style: GoogleFonts.balooTammudu2(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF518427),
                                      height: 1.1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Instruction tip
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        hasSensor
                            ? (isAligned
                                ? '✨ Alhamdulillah! Anda sedang menghadap kiblat.'
                                : 'Letakkan ponsel di bidang datar, lalu putar perlahan hingga jarum hijau menunjuk ke atas.')
                            : 'Sensor kompas tidak aktif pada perangkat ini. Silakan gunakan sudut ${qiblaAngle.toStringAsFixed(1)}° sebagai acuan kompas manual.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          fontWeight: isAligned ? FontWeight.w600 : FontWeight.w400,
                          color: isAligned ? const Color(0xFF2E7D32) : const Color(0xFF55684B),
                          height: 1.4,
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ────────────── COMPASS DIAL PAINTER ──────────────
class _CompassDialPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final tickPaint = Paint()
      ..color = const Color(0xFFB0C5A4)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    final majorTickPaint = Paint()
      ..color = const Color(0xFF518427)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final cardinalPoints = {
      0: 'U',    // Utara
      90: 'T',   // Timur
      180: 'S',  // Selatan
      270: 'B',  // Barat
    };

    // Draw 360-degree ticks (every 15 degrees)
    for (int deg = 0; deg < 360; deg += 15) {
      final isMajor = deg % 90 == 0;
      final isSemiMajor = deg % 45 == 0;
      final rad = (deg - 90) * (math.pi / 180);

      final double tickLength = isMajor ? 12 : (isSemiMajor ? 8 : 5);
      final p1 = Offset(
        center.dx + (radius - 10) * math.cos(rad),
        center.dy + (radius - 10) * math.sin(rad),
      );
      final p2 = Offset(
        center.dx + (radius - 10 - tickLength) * math.cos(rad),
        center.dy + (radius - 10 - tickLength) * math.sin(rad),
      );

      canvas.drawLine(p1, p2, isMajor ? majorTickPaint : tickPaint);

      if (isMajor) {
        final label = cardinalPoints[deg]!;
        final textPainter = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: deg == 0 ? const Color(0xFFD32F2F) : const Color(0xFF234410),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        final labelRadius = radius - 32;
        final labelOffset = Offset(
          center.dx + labelRadius * math.cos(rad) - textPainter.width / 2,
          center.dy + labelRadius * math.sin(rad) - textPainter.height / 2,
        );
        textPainter.paint(canvas, labelOffset);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ────────────── CUSTOM PAINTER (Circle Progress) ──────────────
class _CircleProgressPainter extends CustomPainter {
  final double progress;

  _CircleProgressPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 6;
    const strokeWidth = 9.0;

    // Background circle
    final bgPaint = Paint()
      ..color = const Color(0xFFD4E8B0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, bgPaint);

    // Progress arc
    final fgPaint = Paint()
      ..color = const Color(0xFF518427)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(_CircleProgressPainter old) => old.progress != progress;
}

// ────────────── SPEECH BUBBLE ARROW CLIPPER ──────────────
class _SpeechArrowClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width, 0);
    path.lineTo(size.width * 0.7, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

