import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/utils/hijri_helper.dart';
import '../../core/widgets/custom_back_button.dart';
import '../../models/fasting_plan.dart';
import '../../models/puasa_api_model.dart';
import '../../providers/fasting_provider.dart';
import '../../providers/habit_provider.dart';
import 'tambah_puasa_screen.dart';
import 'pengaturan_alarm_puasa_screen.dart';
import 'tidak_puasa_screen.dart';
import 'riwayat_puasa_screen.dart';

class PuasaScreen extends StatelessWidget {
  const PuasaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FastingProvider>();
    final currentMonth = provider.currentMonth;
    final plansThisMonth = provider.getPlansForCurrentMonth();

    final completedCount = plansThisMonth.where((p) => p.status == FastingStatus.completed).length;
    final totalCount = plansThisMonth.length;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAF8),
      appBar: AppBar(
        backgroundColor: const Color(0xFF518427),
        elevation: 0,
        centerTitle: false,
        leadingWidth: 56,
        leading: const Padding(
          padding: EdgeInsets.only(left: 10),
          child: CustomBackButton(),
        ),
        titleSpacing: 10,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Puasa',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            Text(
              'Jadwal Puasa-mu Bulan Ini',
              style: GoogleFonts.inter(
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.alarm_rounded, color: Colors.white),
            tooltip: 'Pengaturan Alarm',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PengaturanAlarmPuasaScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.history_rounded, color: Colors.white),
            tooltip: 'Riwayat Puasa',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const RiwayatPuasaScreen()),
              );
            },
          ),
        ],
      ),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF518427)))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── 1. Card Target Puasa (Kalender) ──
                  _buildCalendarCard(context, provider, currentMonth),

                  if (provider.todayApiData?.puasaTerdekat != null) ...[
                    const SizedBox(height: 14),
                    _buildPuasaTerdekatCard(context, provider, provider.todayApiData!.puasaTerdekat!),
                  ],

                  const SizedBox(height: 20),

                  // ── 2. Header Puasa Bulan Ini ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded, size: 18, color: Color(0xFF2E7D32)),
                          const SizedBox(width: 8),
                          Text(
                            'Puasa Bulan Ini',
                            style: GoogleFonts.inter(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1E293B),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$completedCount/$totalCount',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF2E7D32),
                              ),
                            ),
                          ),
                        ],
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const TambahPuasaScreen()),
                          );
                        },
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('Tambah'),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF2E7D32),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // ── 3. List Puasa Bulan Ini ──
                  if (plansThisMonth.isEmpty)
                    _buildEmptyState(context)
                  else
                    ...plansThisMonth.map((plan) => _buildFastingPlanCard(context, provider, plan)),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const TambahPuasaScreen()),
          );
        },
        backgroundColor: const Color(0xFF518427),
        foregroundColor: Colors.white,
        elevation: 4,
        child: const Icon(Icons.add_rounded, size: 28),
      ),
    );
  }

  // ── Card Kalender Target Puasa ─────────────────────────
  Widget _buildCalendarCard(BuildContext context, FastingProvider provider, DateTime currentMonth) {
    final hijriRange = HijriHelper.getHijriMonthRangeForGregorianMonth(currentMonth.year, currentMonth.month);
    final monthName = HijriHelper.getMonthNameIndonesian(currentMonth.month);
    final isCurrentMonth = DateTime.now().year == currentMonth.year && DateTime.now().month == currentMonth.month;
    final hijriDisplay = (isCurrentMonth && provider.todayApiData != null)
        ? provider.todayApiData!.hijri.formatted
        : hijriRange;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Row Judul & Navigasi Bulan
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.calendar_month_rounded, size: 18, color: Color(0xFF518427)),
                        const SizedBox(width: 6),
                        Text(
                          'Target Puasa',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        if (provider.isApiLoading) ...[
                          const SizedBox(width: 8),
                          const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF518427),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$monthName ${currentMonth.year}',
                      style: GoogleFonts.inter(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1E293B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      hijriDisplay,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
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
                    onPressed: provider.previousMonth,
                    icon: const Icon(Icons.chevron_left_rounded, size: 22),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFF1F5F9),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.all(6),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: provider.nextMonth,
                    icon: const Icon(Icons.chevron_right_rounded, size: 22),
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

          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 12),

          // Header Hari (Min, Sen, Sel, Rab, Kam, Jum, Sab)
          Row(
            children: const [
              Expanded(child: _DayHeader('Min')),
              Expanded(child: _DayHeader('Sen')),
              Expanded(child: _DayHeader('Sel')),
              Expanded(child: _DayHeader('Rab')),
              Expanded(child: _DayHeader('Kam')),
              Expanded(child: _DayHeader('Jum')),
              Expanded(child: _DayHeader('Sab')),
            ],
          ),

          const SizedBox(height: 8),

          // Grid Tanggal Kalender
          _buildMonthGrid(context, provider, currentMonth),

          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 10),

          // Legenda Status
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: const [
              _LegendItem(color: Color(0xFF2E7D32), label: 'Selesai'),
              _LegendItem(color: Color(0xFFC8E6C9), label: 'Direncanakan', isBorder: true),
              _LegendItem(color: Color(0xFFFEF08A), label: 'Sunnah (API)', isBorder: true),
              _LegendItem(color: Color(0xFFFFCDD2), label: 'Tidak Berpuasa', isRed: true),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMonthGrid(BuildContext context, FastingProvider provider, DateTime currentMonth) {
    final year = currentMonth.year;
    final month = currentMonth.month;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final firstWeekday = DateTime(year, month, 1).weekday % 7; // 0 = Minggu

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
        final plan = provider.getPlanForDate(date);
        final apiPuasa = provider.getApiPuasaForDate(date);
        final hasApiPuasa = apiPuasa != null && apiPuasa.puasa.isNotEmpty;
        final hijri = HijriHelper.fromGregorian(date);

        Color? bgColor;
        Color textColor = const Color(0xFF334155);
        Border? border;

        if (plan != null) {
          switch (plan.status) {
            case FastingStatus.completed:
              bgColor = const Color(0xFF2E7D32);
              textColor = Colors.white;
              break;
            case FastingStatus.planned:
            case FastingStatus.fasting:
              bgColor = const Color(0xFFE8F5E9);
              textColor = const Color(0xFF1B5E20);
              border = Border.all(color: const Color(0xFF81C784), width: 1.5);
              break;
            case FastingStatus.skipped:
              bgColor = const Color(0xFFFFEBEE);
              textColor = const Color(0xFFC62828);
              border = Border.all(color: const Color(0xFFEF9A9A), width: 1.5);
              break;
          }
        } else if (hasApiPuasa) {
          // Highlight hari puasa sunnah dari API
          bgColor = const Color(0xFFFEF9C3);
          textColor = const Color(0xFF854D0E);
          border = Border.all(color: const Color(0xFFFACC15), width: 1.2);
        }

        final isToday = DateTime.now().year == year &&
            DateTime.now().month == month &&
            DateTime.now().day == dayNum;

        return InkWell(
          onTap: () {
            if (plan != null) {
              _showPlanOptionsSheet(context, provider, plan);
            } else if (hasApiPuasa) {
              _showApiPuasaSheet(context, provider, date, apiPuasa);
            }
          },
          borderRadius: BorderRadius.circular(10),
          child: Container(
            margin: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              color: bgColor ?? (isToday ? const Color(0xFFF1F5F9) : Colors.transparent),
              borderRadius: BorderRadius.circular(10),
              border: border ?? (isToday ? Border.all(color: const Color(0xFF94A3B8)) : null),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$dayNum',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: (plan != null || isToday || hasApiPuasa) ? FontWeight.w800 : FontWeight.w500,
                    color: textColor,
                  ),
                ),
                Text(
                  '${hijri.day}',
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    color: plan?.status == FastingStatus.completed
                        ? Colors.white.withValues(alpha: 0.8)
                        : (hasApiPuasa ? const Color(0xFFA16207) : Colors.grey.shade500),
                  ),
                ),
                if (hasApiPuasa && plan == null) ...[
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

  // ── Card Rencana Puasa dalam Daftar ───────────────────
  Widget _buildFastingPlanCard(BuildContext context, FastingProvider provider, FastingPlan plan) {
    final dayName = HijriHelper.getDayNameIndonesian(plan.date);
    final monthName = HijriHelper.getMonthNameIndonesian(plan.date.month);
    final dateFormatted = '$dayName, ${plan.date.day} $monthName ${plan.date.year}';

    Color cardBg;
    Color iconBg;
    Color statusColor;
    String statusText;

    switch (plan.status) {
      case FastingStatus.completed:
        cardBg = const Color(0xFFF0FDF4);
        iconBg = const Color(0xFFDCFCE7);
        statusColor = const Color(0xFF16A34A);
        statusText = 'Selesai';
        break;
      case FastingStatus.planned:
      case FastingStatus.fasting:
        cardBg = Colors.white;
        iconBg = const Color(0xFFE8F5E9);
        statusColor = const Color(0xFF2E7D32);
        statusText = 'Direncanakan';
        break;
      case FastingStatus.skipped:
        cardBg = const Color(0xFFFEF2F2);
        iconBg = const Color(0xFFFEE2E2);
        statusColor = const Color(0xFFDC2626);
        statusText = 'Tidak Puasa (${plan.skippedReason?.displayName ?? "Batal"})';
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.nightlight_round, color: Color(0xFF2E7D32), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plan.planName,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E293B),
                  ),
                ),
                if (plan.notes != null && plan.notes!.trim().isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    plan.notes!,
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      fontStyle: FontStyle.italic,
                      color: Colors.grey.shade600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 2),
                Text(
                  dateFormatted,
                  style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 4),
                Text(
                  statusText,
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.more_vert_rounded, color: Colors.grey),
            onPressed: () => _showPlanOptionsSheet(context, provider, plan),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Icon(Icons.event_note_rounded, size: 50, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          Text(
            'Belum ada target puasa bulan ini',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF334155),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Mulai rencanakan puasa sunnah Senin-Kamis, Daud, atau Syawal dengan menekan tombol di bawah.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade500),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TambahPuasaScreen()),
              );
            },
            icon: const Icon(Icons.add_rounded),
            label: const Text('Rencanakan Puasa'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF518427),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  // ── Bottom Sheet Opsi untuk Satu Tanggal ───────────────
  void _showPlanOptionsSheet(BuildContext context, FastingProvider provider, FastingPlan plan) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '${plan.planName} - ${plan.date.day} ${HijriHelper.getMonthNameIndonesian(plan.date.month)}',
              style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),

            // Tandai Selesai
            ListTile(
              leading: const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF2E7D32)),
              title: const Text('Tandai Puasa Selesai'),
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                final habitProvider = context.read<HabitProvider>();
                Navigator.pop(context);
                final done = await provider.markCompleted(plan.id);
                if (done && DateUtils.isSameDay(plan.date, DateTime.now())) {
                  habitProvider.markFeatureHabitCompleted('puasa');
                }
                if (!done) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Puasa ini belum bisa ditandai selesai karena tanggalnya belum tiba.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
            ),

            // Ubah Jadwal Puasa
            ListTile(
              leading: const Icon(Icons.edit_calendar_rounded, color: Color(0xFF2563EB)),
              title: const Text('Ubah Jadwal Puasa'),
              onTap: () async {
                Navigator.pop(context);
                final picked = await showDatePicker(
                  context: context,
                  initialDate: plan.date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2035),
                  builder: (ctx, child) {
                    return Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: const ColorScheme.light(
                          primary: Color(0xFF518427),
                          onPrimary: Colors.white,
                        ),
                      ),
                      child: child!,
                    );
                  },
                );
                if (picked != null) {
                  await provider.removePlan(plan.id);
                  await provider.addPlan(plan.copyWith(
                    date: DateTime(picked.year, picked.month, picked.day),
                  ));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Jadwal puasa berhasil diubah.'),
                        backgroundColor: Color(0xFF518427),
                      ),
                    );
                  }
                }
              },
            ),

            // Tidak Puasa (Catat Alasan)
            ListTile(
              leading: const Icon(Icons.cancel_outlined, color: Color(0xFFDC2626)),
              title: const Text('Catat Tidak Berpuasa'),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => TidakPuasaScreen(planId: plan.id)),
                );
              },
            ),

            // Hapus Rencana
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: Colors.grey),
              title: const Text('Hapus Rencana Ini'),
              onTap: () {
                Navigator.pop(context);
                provider.removePlan(plan.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  // ── Card Puasa Terdekat dari API ───────────────────────
  Widget _buildPuasaTerdekatCard(
    BuildContext context,
    FastingProvider provider,
    PuasaTerdekatInfo terdekat,
  ) {
    final firstPuasa = terdekat.puasa.isNotEmpty ? terdekat.puasa.first : null;
    final selisih = terdekat.selisihHari;
    final badgeText = selisih == 0 ? 'Hari ini!' : (selisih == 1 ? 'Besok!' : '$selisih hari lagi');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEFCE8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFEF08A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF08A),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.event_available_rounded, color: Color(0xFF854D0E), size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Puasa Sunnah Terdekat',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF854D0E),
                        letterSpacing: 0.2,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCA8A04),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        badgeText,
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  firstPuasa?.nama ?? 'Puasa Sunnah',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${terdekat.hari}, ${terdekat.tanggalMasehi} • ${terdekat.hijri}',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: Colors.grey.shade700,
                  ),
                ),
                if (firstPuasa != null && firstPuasa.keutamaan.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    firstPuasa.keutamaan,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                      color: const Color(0xFF475569),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Bottom Sheet Detail Puasa Sunnah dari API ───────────
  void _showApiPuasaSheet(
    BuildContext context,
    FastingProvider provider,
    DateTime date,
    JadwalPuasaDayItem apiPuasa,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final p = apiPuasa.puasa.isNotEmpty ? apiPuasa.puasa.first : null;
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF9C3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.star_rounded, color: Color(0xFFCA8A04), size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p?.nama ?? 'Puasa Sunnah',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                        Text(
                          '${apiPuasa.hari}, ${date.day} ${HijriHelper.getMonthNameIndonesian(date.month)} ${date.year}',
                          style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (p != null && p.keutamaan.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.format_quote_rounded, size: 18, color: Color(0xFF518427)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          p.keutamaan,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontStyle: FontStyle.italic,
                            color: const Color(0xFF334155),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    FastingType type = FastingType.seninKamis;
                    final nameLower = (p?.nama ?? '').toLowerCase();
                    if (nameLower.contains('daud')) {
                      type = FastingType.daud;
                    } else if (nameLower.contains('ayyamul') || nameLower.contains('bidh')) {
                      type = FastingType.ayyamulBidh;
                    } else if (nameLower.contains('syawal')) {
                      type = FastingType.syawal;
                    }
                    provider.addPlan(FastingPlan(
                      id: 'plan_${date.millisecondsSinceEpoch}',
                      date: date,
                      type: type,
                      status: FastingStatus.planned,
                    ));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Berhasil menjadwalkan ${p?.nama ?? 'puasa'}'),
                        backgroundColor: const Color(0xFF518427),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add_task_rounded, color: Colors.white, size: 18),
                  label: const Text(
                    'Jadwalkan Puasa Ini',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF518427),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DayHeader extends StatelessWidget {
  final String label;
  const _DayHeader(this.label);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: Colors.grey.shade500,
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final bool isBorder;
  final bool isRed;

  const _LegendItem({
    required this.color,
    required this.label,
    this.isBorder = false,
    this.isRed = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: isBorder ? const Color(0xFFE8F5E9) : color,
            borderRadius: BorderRadius.circular(3),
            border: isBorder ? Border.all(color: const Color(0xFF81C784)) : null,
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
