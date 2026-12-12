import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/widgets/custom_back_button.dart';

/// Warna & komponen bersama untuk halaman informasi di Profil
/// (Pusat Bantuan, Tentang Muslim Habit, Panduan Komunitas).
class InfoColors {
  static const background = Color(0xFFF7F6EE);
  static const primary = Color(0xFF518427);
  static const dark = Color(0xFF2E5714);
  static const text = Color(0xFF1E3710);
  static const muted = Color(0xFF75856B);
  static const border = Color(0xFFE2EADF);
  static const soft = Color(0xFFEAF2E1);
}

PreferredSizeWidget buildInfoAppBar(String title) {
  return AppBar(
    backgroundColor: InfoColors.background,
    elevation: 0,
    scrolledUnderElevation: 0,
    leadingWidth: 56,
    leading: const Padding(
      padding: EdgeInsets.only(left: 10),
      child: CustomBackButton(isLightBackground: true),
    ),
    title: Text(
      title,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: InfoColors.dark,
      ),
    ),
  );
}

/// Kartu putih berbingkai tipis.
class InfoCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const InfoCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: InfoColors.border),
      ),
      child: child,
    );
  }
}

class InfoSectionTitle extends StatelessWidget {
  final String text;
  const InfoSectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(
        text.toUpperCase(),
        style: GoogleFonts.plusJakartaSans(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          color: InfoColors.muted,
        ),
      ),
    );
  }
}

/// Baris ikon + judul + deskripsi, untuk daftar fitur atau langkah.
class InfoFeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const InfoFeatureRow({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: InfoColors.soft,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 20, color: InfoColors.primary),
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
                  description,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    height: 1.45,
                    color: InfoColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Pertanyaan yang bisa dibuka-tutup.
class InfoFaqTile extends StatelessWidget {
  final String question;
  final String answer;
  final bool initiallyExpanded;

  const InfoFaqTile({
    super.key,
    required this.question,
    required this.answer,
    this.initiallyExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        tilePadding: const EdgeInsets.symmetric(horizontal: 4),
        childrenPadding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
        iconColor: InfoColors.primary,
        collapsedIconColor: InfoColors.muted,
        title: Text(
          question,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: InfoColors.text,
          ),
        ),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              answer,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                height: 1.5,
                color: const Color(0xFF556050),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
