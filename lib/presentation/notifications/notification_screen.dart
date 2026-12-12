import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/widgets/custom_back_button.dart';
import '../../models/app_notification_model.dart';
import '../../models/community/community_notification_model.dart';
import '../../providers/community_provider.dart';
import '../../providers/notification_provider.dart';

/// Halaman Daftar Notifikasi Muslim Habit
class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  String _selectedFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final notifProv = context.watch<NotificationProvider>();
    final communityProv = context.watch<CommunityProvider?>();
    final allAppNotifs = notifProv.notifications;
    final communityNotifs =
        communityProv?.notifications ?? const <CommunityNotificationModel>[];

    final List<Object> filteredItems = [];
    if (_selectedFilter == 'all') {
      filteredItems.addAll(allAppNotifs);
      filteredItems.addAll(communityNotifs);
      filteredItems.sort((a, b) {
        final ta = a is AppNotificationModel
            ? a.timestamp
            : (a as CommunityNotificationModel).createdAt;
        final tb = b is AppNotificationModel
            ? b.timestamp
            : (b as CommunityNotificationModel).createdAt;
        return tb.compareTo(ta);
      });
    } else if (_selectedFilter == 'komunitas') {
      filteredItems.addAll(communityNotifs);
    } else {
      final cat = AppNotificationCategory.values.firstWhere(
        (c) => c.name == _selectedFilter,
        orElse: () => AppNotificationCategory.info,
      );
      filteredItems.addAll(allAppNotifs.where((n) => n.category == cat));
    }

    final unreadCount =
        notifProv.unreadCount + (communityProv?.unreadNotificationCount ?? 0);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F6EE),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F6EE),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 10,
        leadingWidth: 58,
        leading: const Padding(
          padding: EdgeInsets.only(left: 10),
          child: CustomBackButton(isLightBackground: true),
        ),
        title: Text(
          'Notifikasi',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF518427),
          ),
        ),
        actions: [
          if (unreadCount > 0)
            TextButton.icon(
              onPressed: () {
                notifProv.markAllAsRead();
                communityProv?.markAllNotificationsRead();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Semua notifikasi ditandai sudah dibaca.'),
                    duration: Duration(milliseconds: 1200),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              icon: const Icon(Icons.done_all_rounded, size: 16, color: Color(0xFF518427)),
              label: Text(
                'Tandai Dibaca',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF518427),
                ),
              ),
            ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded, color: Color(0xFF2E5714)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            onSelected: (val) {
              if (val == 'clear_all') {
                _showClearAllDialog(context, notifProv);
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'clear_all',
                child: Row(
                  children: [
                    Icon(Icons.delete_sweep_rounded, color: Color(0xFFEF4444), size: 18),
                    SizedBox(width: 8),
                    Text('Hapus Semua Notifikasi'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // ── FILTER TABS ──
          _buildFilterChips(),

          // ── LIST NOTIFIKASI ──
          Expanded(
            child: filteredItems.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    physics: const BouncingScrollPhysics(),
                    itemCount: filteredItems.length,
                    itemBuilder: (context, index) {
                      final item = filteredItems[index];
                      if (item is CommunityNotificationModel) {
                        return _buildCommunityNotificationCard(
                          context,
                          communityProv,
                          item,
                        );
                      }
                      return _buildNotificationCard(
                        context,
                        notifProv,
                        item as AppNotificationModel,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    const filters = [
      {'label': 'Semua', 'key': 'all'},
      {'label': 'Ibadah', 'key': 'ibadah'},
      {'label': 'Habit', 'key': 'habit'},
      {'label': 'Streak', 'key': 'streak'},
      {'label': 'Komunitas', 'key': 'komunitas'},
      {'label': 'Info', 'key': 'info'},
    ];

    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final f = filters[index];
          final key = f['key']!;
          final isSelected = _selectedFilter == key;

          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedFilter = key;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF518427) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? const Color(0xFF518427) : const Color(0xFFE5E7EB),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  f['label']!,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected ? Colors.white : const Color(0xFF4B5563),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCommunityNotificationCard(
    BuildContext context,
    CommunityProvider? communityProv,
    CommunityNotificationModel item,
  ) {
    IconData icon;
    Color color;
    String title;

    switch (item.type) {
      case NotificationType.friendRequest:
        icon = Icons.person_add_rounded;
        color = const Color(0xFF2563EB);
        title = 'Permintaan Pertemanan';
        break;
      case NotificationType.friendAccepted:
        icon = Icons.person_add_rounded;
        color = const Color(0xFF2563EB);
        title = 'Pertemanan Diterima';
        break;
      case NotificationType.newChat:
        icon = Icons.chat_bubble_rounded;
        color = const Color(0xFF10B981);
        title = 'Pesan Baru';
        break;
      case NotificationType.postComment:
        icon = Icons.mode_comment_rounded;
        color = const Color(0xFFF59E0B);
        title = 'Komentar Postingan';
        break;
      case NotificationType.postLike:
        icon = Icons.favorite_rounded;
        color = const Color(0xFFEF4444);
        title = 'Suka Postingan';
        break;
      case NotificationType.communityJoined:
      case NotificationType.communityInvite:
      case NotificationType.announcement:
        icon = Icons.groups_rounded;
        color = const Color(0xFF518427);
        title = 'Aktivitas Komunitas';
        break;
    }

    final timeStr = _formatTimestamp(item.createdAt);

    return GestureDetector(
      onTap: () {
        if (!item.isRead) {
          communityProv?.markAllNotificationsRead();
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: item.isRead ? Colors.white : const Color(0xFFF2F9E8),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: item.isRead ? const Color(0xFFE5E7EB) : const Color(0xFFBCE388),
            width: item.isRead ? 1.0 : 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: item.isRead
                  ? Colors.black.withValues(alpha: 0.02)
                  : const Color(0xFF518427).withValues(alpha: 0.06),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w800,
                            color: const Color(0xFF1F2937),
                          ),
                        ),
                      ),
                      if (!item.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(left: 6),
                          decoration: const BoxDecoration(
                            color: Color(0xFF518427),
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.message,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: const Color(0xFF4B5563),
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    timeStr,
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      color: const Color(0xFF9CA3AF),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationCard(
    BuildContext context,
    NotificationProvider notifProv,
    AppNotificationModel item,
  ) {
    final timeStr = _formatTimestamp(item.timestamp);

    return Dismissible(
      key: Key(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: const Color(0xFFEF4444),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 24),
      ),
      onDismissed: (_) {
        notifProv.deleteNotification(item.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Notifikasi "${item.title}" dihapus.'),
            duration: const Duration(seconds: 1),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      child: GestureDetector(
        onTap: () {
          if (!item.isRead) {
            notifProv.markAsRead(item.id);
          }
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: item.isRead ? Colors.white : const Color(0xFFF2F9E8),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: item.isRead ? const Color(0xFFE5E7EB) : const Color(0xFFBCE388),
              width: item.isRead ? 1.0 : 1.3,
            ),
            boxShadow: [
              BoxShadow(
                color: item.isRead
                    ? Colors.black.withValues(alpha: 0.02)
                    : const Color(0xFF518427).withValues(alpha: 0.06),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon Kategori
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: item.categoryColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  item.iconData,
                  color: item.categoryColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),

              // Konten Notifikasi
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13.5,
                              fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w800,
                              color: const Color(0xFF1F2937),
                            ),
                          ),
                        ),
                        if (!item.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(left: 6),
                            decoration: const BoxDecoration(
                              color: Color(0xFF518427),
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.message,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: const Color(0xFF4B5563),
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      timeStr,
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        color: const Color(0xFF9CA3AF),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              // Tombol Opsi / Hapus
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF9CA3AF)),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () {
                  notifProv.deleteNotification(item.id);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFFEFF7E0),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_off_outlined,
                size: 40,
                color: Color(0xFF518427),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Belum Ada Notifikasi',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1E350E),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Pengingat ibadah, progres habit, dan motivasi harianmu akan muncul di sini.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                color: const Color(0xFF75856B),
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showClearAllDialog(BuildContext context, NotificationProvider notifProv) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Hapus Semua Notifikasi?',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        content: Text(
          'Semua daftar notifikasi akan dihapus secara permanen.',
          style: GoogleFonts.inter(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              notifProv.clearAll();
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inMinutes < 1) {
      return 'Baru saja';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes} menit yang lalu';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} jam yang lalu';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} hari yang lalu';
    } else {
      return DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(dt);
    }
  }
}
