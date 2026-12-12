import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../features/mascot/screens/chatbot_screen.dart';
import 'community_guide_screen.dart';
import 'widgets/info_page_widgets.dart';

class _Faq {
  final String category;
  final String question;
  final String answer;
  const _Faq(this.category, this.question, this.answer);
}

/// Pusat Bantuan: pertanyaan umum per kategori, bisa dicari.
class HelpCenterScreen extends StatefulWidget {
  const HelpCenterScreen({super.key});

  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  static const _all = 'Semua';

  static const List<(String, IconData)> _categories = [
    (_all, Icons.apps_rounded),
    ('Akun', Icons.person_rounded),
    ('Habit', Icons.check_circle_rounded),
    ('Salat & Adzan', Icons.mosque_rounded),
    ('Al-Qur\'an', Icons.menu_book_rounded),
    ('Puasa', Icons.nightlight_round),
    ('Komunitas', Icons.groups_rounded),
  ];

  static const List<_Faq> _faqs = [
    // Akun
    _Faq('Akun', 'Bagaimana cara membuat akun?',
        'Buka halaman Daftar, lalu isi nama, email, dan kata sandi (minimal 6 karakter). '
        'Bisa juga menekan logo Google di bagian bawah untuk daftar sekali ketuk. '
        'Setelah daftar, kami mengirim email verifikasi ke alamat Anda.'),
    _Faq('Akun', 'Saya lupa kata sandi, apa yang harus dilakukan?',
        'Di halaman Masuk, tekan "Lupa kata sandi?" lalu masukkan email akun Anda. '
        'Tautan untuk membuat kata sandi baru akan dikirim ke email tersebut. '
        'Jika sudah masuk, Anda juga bisa memintanya dari Profil > Pengaturan Akun.'),
    _Faq('Akun', 'Apakah data ibadah saya hilang jika ganti HP?',
        'Tidak, selama Anda masuk dengan akun yang sama. Data dicadangkan ke akun Anda '
        '(Profil > Backup & Sinkronisasi) dan dipulihkan otomatis saat masuk di HP baru.'),
    _Faq('Akun', 'Satu HP dipakai bergantian dengan akun berbeda, apakah datanya tercampur?',
        'Tidak. Saat akun lain masuk, data akun sebelumnya disimpan ke akunnya lalu '
        'dibersihkan dari HP, kemudian data akun yang baru dipulihkan.'),
    // Habit
    _Faq('Habit', 'Bagaimana cara menambah target ibadah?',
        'Buka Profil > Target Ibadah, atau menu Habit lalu tekan tombol edit jadwal. '
        'Pilih ibadah yang ingin dijadikan target harian.'),
    _Faq('Habit', 'Bagaimana streak dihitung?',
        'Streak bertambah satu setiap hari Anda menyelesaikan target ibadah harian. '
        'Jika satu hari terlewat, streak dimulai lagi dari awal.'),
    _Faq('Habit', 'Untuk apa poin (XP) dan level?',
        'Setiap ibadah yang dicentang memberi poin. Poin menaikkan level dan membuka '
        'penghargaan (badge) serta aksesori untuk maskot Nunu.'),
    // Salat & Adzan
    _Faq('Salat & Adzan', 'Kenapa adzan tidak berbunyi?',
        'Pastikan Adzan Otomatis dan adzan untuk salat tersebut aktif di layar Edit Alarm. '
        'Izinkan notifikasi dan "Alarm & pengingat" untuk Muslim Habit. Di HP Xiaomi, Oppo, '
        'atau Vivo, aktifkan juga Mulai Otomatis (Autostart) dan atur baterai ke '
        '"Tidak dibatasi".'),
    _Faq('Salat & Adzan', 'Apa beda Alarm dan Adzan?',
        'Adzan berkumandang tepat saat waktu salat masuk. Alarm adalah pengingat tambahan '
        'di jam yang Anda pilih sendiri, misalnya 15 menit sebelum Subuh, dan memakai nada '
        'alarm (Genta Islami, Nada Lembut, Bel Tradisional, atau Bedug), bukan suara adzan.'),
    _Faq('Salat & Adzan', 'Bagaimana cara mematikan alarm?',
        'Saat berbunyi, tekan "Hentikan" atau "Tunda 5 Menit" pada notifikasi. Untuk '
        'mematikan seterusnya, buka Edit Alarm, matikan sakelar Alarm, lalu tekan Simpan. '
        'Alarm yang dibiarkan juga berhenti sendiri setelah 2 menit.'),
    _Faq('Salat & Adzan', 'Jadwal salat tidak sesuai dengan kota saya.',
        'Jadwal mengikuti kota yang dipilih. Ganti kota di halaman Salat agar waktu '
        'salat dan adzan menyesuaikan.'),
    // Al-Qur'an
    _Faq('Al-Qur\'an', 'Apakah Al-Qur\'an bisa dibaca tanpa internet?',
        'Ya. Teks Al-Qur\'an, doa, dan dzikir tersimpan di aplikasi sehingga tetap bisa '
        'dibuka tanpa koneksi internet.'),
    _Faq('Al-Qur\'an', 'Bagaimana cara membuat target khatam?',
        'Buka menu Khatam, tentukan target selesai, lalu aplikasi membagi bacaan harian '
        'dan mengingatkan Anda setiap hari.'),
    // Puasa
    _Faq('Puasa', 'Bagaimana cara mengatur alarm sahur dan berbuka?',
        'Buka menu Puasa > Pengaturan Alarm. Pilih nada untuk sahur dan berbuka. Alarm '
        'hanya berbunyi pada hari yang Anda rencanakan untuk berpuasa.'),
    _Faq('Puasa', 'Kalender puasa sunnah ada di mana?',
        'Di menu Puasa terdapat kalender yang menandai puasa sunnah seperti Senin-Kamis, '
        'Ayyamul Bidh, dan Arafah, yang bisa langsung ditambahkan ke rencana.'),
    // Komunitas
    _Faq('Komunitas', 'Kenapa muncul "Akses ditolak" di Komunitas?',
        'Artinya aturan keamanan server belum mengizinkan aksi tersebut. Pastikan Anda sudah '
        'masuk dengan akun. Jika tetap muncul, hubungi pengelola aplikasi karena aturan '
        'Firestore perlu diperbarui.'),
    _Faq('Komunitas', 'Bagaimana cara menambah teman?',
        'Buka Komunitas > Tambah Teman, cari nama teman Anda, lalu tekan ikon tambah. '
        'Teman Anda perlu menerima permintaan itu sebelum kalian bisa saling chat.'),
    _Faq('Komunitas', 'Apakah email saya terlihat oleh pengguna lain?',
        'Tidak. Pengguna lain hanya melihat nama dan foto profil Anda. Email dan nomor '
        'telepon tidak pernah dibagikan.'),
  ];

  final _searchCtrl = TextEditingController();
  String _query = '';
  String _category = _all;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<_Faq> get _visible {
    final q = _query.toLowerCase().trim();
    return _faqs.where((f) {
      if (_category != _all && f.category != _category) return false;
      if (q.isEmpty) return true;
      return f.question.toLowerCase().contains(q) || f.answer.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;

    return Scaffold(
      backgroundColor: InfoColors.background,
      appBar: buildInfoAppBar('Pusat Bantuan'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          // Sapaan + pencarian
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF518427), Color(0xFF3B6114)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Assalamu\'alaikum 👋',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Ada yang bisa kami bantu?',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  style: GoogleFonts.plusJakartaSans(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Cari pertanyaan, misalnya "alarm"',
                    hintStyle: GoogleFonts.plusJakartaSans(fontSize: 13, color: InfoColors.muted),
                    prefixIcon: const Icon(Icons.search_rounded, color: InfoColors.primary),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close_rounded, color: InfoColors.muted),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Kategori
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final (label, icon) = _categories[i];
                final selected = _category == label;
                return ChoiceChip(
                  selected: selected,
                  showCheckmark: false,
                  avatar: Icon(icon, size: 16, color: selected ? Colors.white : InfoColors.primary),
                  label: Text(label),
                  labelStyle: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : InfoColors.dark,
                  ),
                  selectedColor: InfoColors.primary,
                  backgroundColor: Colors.white,
                  side: BorderSide(color: selected ? InfoColors.primary : InfoColors.border),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  onSelected: (_) => setState(() => _category = label),
                );
              },
            ),
          ),

          InfoSectionTitle(
            _query.isEmpty ? 'Pertanyaan Umum' : '${visible.length} hasil untuk "$_query"',
          ),
          InfoCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: visible.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      children: [
                        const Icon(Icons.search_off_rounded, size: 36, color: InfoColors.muted),
                        const SizedBox(height: 8),
                        Text(
                          'Belum ada jawaban untuk itu.\nCoba tanyakan langsung ke Nunu di bawah.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(fontSize: 12.5, color: InfoColors.muted),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < visible.length; i++) ...[
                        if (i > 0) const Divider(height: 1, color: Color(0xFFF0F2EB)),
                        InfoFaqTile(
                          question: visible[i].question,
                          answer: visible[i].answer,
                          initiallyExpanded: _query.isNotEmpty && visible.length <= 2,
                        ),
                      ],
                    ],
                  ),
          ),

          const InfoSectionTitle('Masih butuh bantuan?'),
          _HelpAction(
            icon: Icons.smart_toy_rounded,
            title: 'Tanya Nunu',
            subtitle: 'Asisten Muslim Habit siap menjawab pertanyaan Anda',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChatbotScreen()),
            ),
          ),
          const SizedBox(height: 10),
          _HelpAction(
            icon: Icons.groups_rounded,
            title: 'Panduan Fitur Komunitas',
            subtitle: 'Cara bergabung, berteman, chat, dan menjaga adab',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CommunityGuideScreen()),
            ),
          ),
        ],
      ),
    );
  }
}

class _HelpAction extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _HelpAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: InfoColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: InfoColors.soft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: InfoColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: InfoColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.plusJakartaSans(fontSize: 12, color: InfoColors.muted),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: InfoColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
