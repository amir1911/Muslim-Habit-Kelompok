import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'widgets/info_page_widgets.dart';

/// Panduan fitur Komunitas: apa saja yang bisa dilakukan dan adabnya.
class CommunityGuideScreen extends StatelessWidget {
  const CommunityGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: InfoColors.background,
      appBar: buildInfoAppBar('Fitur Komunitas'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: InfoColors.soft,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: const BoxDecoration(
                    color: InfoColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.groups_rounded, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tumbuh bersama dalam kebaikan',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: InfoColors.dark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Saling menyemangati ibadah bersama teman dan komunitas yang sevisi.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          height: 1.4,
                          color: InfoColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const InfoSectionTitle('Yang bisa Anda lakukan'),
          const InfoCard(
            child: Column(
              children: [
                InfoFeatureRow(
                  icon: Icons.travel_explore_rounded,
                  title: 'Temukan & gabung komunitas',
                  description:
                      'Jelajahi komunitas di tab Komunitas > Temukan, lalu tekan Gabung. '
                      'Komunitas privat tidak muncul di pencarian.',
                ),
                InfoFeatureRow(
                  icon: Icons.add_circle_rounded,
                  title: 'Buat komunitas sendiri',
                  description:
                      'Beri nama, kategori, dan deskripsi, lalu pilih publik atau privat. '
                      'Anda otomatis menjadi admin komunitas tersebut.',
                ),
                InfoFeatureRow(
                  icon: Icons.forum_rounded,
                  title: 'Posting, suka, dan komentar',
                  description:
                      'Bagikan cerita ibadah atau pengingat. Anggota lain bisa menyukai '
                      'dan mengomentari, dan Anda mendapat notifikasinya.',
                ),
                InfoFeatureRow(
                  icon: Icons.person_add_alt_1_rounded,
                  title: 'Tambah teman',
                  description:
                      'Cari nama pengguna di Tambah Teman lalu kirim permintaan. Setelah '
                      'diterima, kalian resmi berteman.',
                ),
                InfoFeatureRow(
                  icon: Icons.chat_rounded,
                  title: 'Chat dengan teman',
                  description:
                      'Pesan terkirim langsung dan hanya bisa dibaca oleh Anda dan teman '
                      'yang diajak bicara.',
                ),
                InfoFeatureRow(
                  icon: Icons.notifications_active_rounded,
                  title: 'Notifikasi komunitas',
                  description:
                      'Lihat permintaan pertemanan, komentar baru, dan anggota yang '
                      'bergabung lewat ikon orang di pojok kanan atas Komunitas.',
                ),
              ],
            ),
          ),

          const InfoSectionTitle('Mulai dalam 3 langkah'),
          const InfoCard(
            child: Column(
              children: [
                _Step(number: 1, text: 'Masuk dengan akun Anda. Komunitas butuh akun agar teman bisa menemukan Anda.'),
                _Step(number: 2, text: 'Gabung ke satu komunitas atau ajak satu teman lewat Tambah Teman.'),
                _Step(number: 3, text: 'Tulis postingan pertama, misalnya target ibadah minggu ini.'),
              ],
            ),
          ),

          const InfoSectionTitle('Adab berkomunitas'),
          const InfoCard(
            child: Column(
              children: [
                InfoFeatureRow(
                  icon: Icons.favorite_rounded,
                  title: 'Berkata baik atau diam',
                  description: 'Gunakan bahasa santun, saling menasihati dengan lembut.',
                ),
                InfoFeatureRow(
                  icon: Icons.verified_user_rounded,
                  title: 'Jaga privasi',
                  description:
                      'Jangan membagikan nomor telepon, alamat, atau data pribadi di postingan. '
                      'Pengguna lain hanya melihat nama dan foto profil Anda.',
                ),
                InfoFeatureRow(
                  icon: Icons.fact_check_rounded,
                  title: 'Pastikan kebenaran',
                  description: 'Sertakan sumber saat membagikan hadits atau ilmu agama.',
                ),
                InfoFeatureRow(
                  icon: Icons.block_rounded,
                  title: 'Hindari riya dan perdebatan',
                  description:
                      'Berbagi untuk menyemangati, bukan untuk pamer atau berselisih.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final int number;
  final String text;
  const _Step({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: InfoColors.primary, shape: BoxShape.circle),
            child: Text(
              '$number',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.plusJakartaSans(fontSize: 13, height: 1.45, color: InfoColors.text),
            ),
          ),
        ],
      ),
    );
  }
}
