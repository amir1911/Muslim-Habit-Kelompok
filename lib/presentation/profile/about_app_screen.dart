import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'widgets/info_page_widgets.dart';

/// Halaman Tentang Muslim Habit.
class AboutAppScreen extends StatelessWidget {
  const AboutAppScreen({super.key});

  /// Samakan dengan `version` di pubspec.yaml.
  static const String appVersion = '1.0.0';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: InfoColors.background,
      appBar: buildInfoAppBar('Tentang Muslim Habit'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          // Identitas aplikasi
          InfoCard(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
            child: Column(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: InfoColors.soft,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.asset(
                      'assets/icon/logo.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.mosque_rounded, color: InfoColors.primary, size: 40),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Muslim Habit',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: InfoColors.dark,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: InfoColors.soft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Versi $appVersion',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: InfoColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Teman harian untuk membangun kebiasaan ibadah yang konsisten, '
                  'sedikit demi sedikit namun istiqamah.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    height: 1.5,
                    color: InfoColors.text,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Kutipan hadits
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF518427), Color(0xFF3B6114)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.format_quote_rounded, color: Colors.white70, size: 26),
                Text(
                  'Amalan yang paling dicintai Allah adalah yang terus-menerus '
                  'dikerjakan walaupun sedikit.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    height: 1.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'HR. Bukhari dan Muslim',
                  style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
          ),

          const InfoSectionTitle('Fitur utama'),
          const InfoCard(
            child: Column(
              children: [
                InfoFeatureRow(
                  icon: Icons.check_circle_rounded,
                  title: 'Habit & streak ibadah',
                  description: 'Target harian, checklist, poin, level, dan penghargaan.',
                ),
                InfoFeatureRow(
                  icon: Icons.mosque_rounded,
                  title: 'Jadwal salat, adzan & kiblat',
                  description: 'Waktu salat sesuai kota, adzan otomatis, alarm, dan arah kiblat.',
                ),
                InfoFeatureRow(
                  icon: Icons.menu_book_rounded,
                  title: 'Al-Qur\'an, tilawah & khatam',
                  description: 'Baca Al-Qur\'an, lacak tilawah dan hafalan, serta target khatam.',
                ),
                InfoFeatureRow(
                  icon: Icons.volunteer_activism_rounded,
                  title: 'Doa, dzikir & tasbih',
                  description: 'Kumpulan doa harian, dzikir pagi-petang, dan tasbih digital.',
                ),
                InfoFeatureRow(
                  icon: Icons.nightlight_round,
                  title: 'Puasa',
                  description: 'Rencana puasa wajib dan sunnah dengan alarm sahur dan berbuka.',
                ),
                InfoFeatureRow(
                  icon: Icons.groups_rounded,
                  title: 'Komunitas',
                  description: 'Berteman, chat, dan berbagi semangat ibadah dalam komunitas.',
                ),
                InfoFeatureRow(
                  icon: Icons.smart_toy_rounded,
                  title: 'Nunu, asisten ibadah',
                  description: 'Maskot yang menemani, mengingatkan, dan menjawab pertanyaan.',
                ),
              ],
            ),
          ),

          const InfoSectionTitle('Privasi'),
          const InfoCard(
            child: Column(
              children: [
                InfoFeatureRow(
                  icon: Icons.cloud_done_rounded,
                  title: 'Data tersimpan di akun Anda',
                  description:
                      'Catatan ibadah disimpan di HP dan dicadangkan ke akun Anda agar '
                      'tidak hilang saat berganti perangkat.',
                ),
                InfoFeatureRow(
                  icon: Icons.lock_rounded,
                  title: 'Tidak dibagikan',
                  description:
                      'Di Komunitas, pengguna lain hanya melihat nama dan foto profil. '
                      'Email Anda tidak ditampilkan.',
                ),
              ],
            ),
          ),

          const InfoSectionTitle('Sumber data'),
          const InfoCard(
            child: Column(
              children: [
                InfoFeatureRow(
                  icon: Icons.auto_stories_rounded,
                  title: 'Al-Qur\'an & doa',
                  description: 'equran.id',
                ),
                InfoFeatureRow(
                  icon: Icons.schedule_rounded,
                  title: 'Jadwal salat, kiblat & hadits',
                  description: 'api.myquran.com',
                ),
                InfoFeatureRow(
                  icon: Icons.calendar_month_rounded,
                  title: 'Kalender Islam & puasa',
                  description: 'api.ahmadsanusi.com',
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          Center(
            child: Text(
              'Dibuat dengan ❤️ oleh Tim Muslim Habit\n© 2026 Muslim Habit',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                height: 1.5,
                color: InfoColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
