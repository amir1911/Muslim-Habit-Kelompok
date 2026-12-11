import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/widgets/custom_back_button.dart';
import '../../services/backup_service.dart';
import '../auth/auth_screen.dart';

class BackupSyncScreen extends StatefulWidget {
  const BackupSyncScreen({super.key});

  @override
  State<BackupSyncScreen> createState() => _BackupSyncScreenState();
}

class _BackupSyncScreenState extends State<BackupSyncScreen> {
  BackupMetadataInfo? _cloudMeta;
  bool _isCheckingCloud = false;
  bool _isOnline = true;
  String? _statusMessage;
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    _refreshCloudInfo();
  }

  Future<void> _refreshCloudInfo() async {
    final backupService = context.read<BackupService>();
    if (!backupService.isLoggedIn) return;

    setState(() => _isCheckingCloud = true);
    final online = await backupService.hasInternetConnection();
    final meta = online ? await backupService.checkCloudBackup() : BackupMetadataInfo.empty();

    if (mounted) {
      setState(() {
        _isOnline = online;
        _cloudMeta = meta;
        _isCheckingCloud = false;
      });
    }
  }

  Future<void> _handleBackupNow() async {
    final backupService = context.read<BackupService>();
    final result = await backupService.backupNow(force: true);
    if (!mounted) return;

    setState(() {
      _statusMessage = result.message;
      _statusIsError = !result.success;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor: result.success
            ? const Color(0xFF518427)
            : (result.queuedOffline ? const Color(0xFFD97706) : const Color(0xFFDC2626)),
      ),
    );

    if (result.success) {
      await _refreshCloudInfo();
    }
  }

  Future<void> _handleRestorePressed() async {
    final backupService = context.read<BackupService>();
    final meta = _cloudMeta ?? await backupService.checkCloudBackup();

    if (!mounted) return;
    if (!meta.exists) {
      setState(() {
        _statusMessage = 'Belum ada data backup di cloud untuk akun ini.';
        _statusIsError = true;
      });
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Pulihkan Data?',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1E3710),
          ),
        ),
        content: Text(
          'Data backup (${meta.totalKeys} item dari ${meta.categories.length} kategori) akan digabungkan dengan aman ke perangkat ini tanpa menghapus progres terbaru.',
          style: GoogleFonts.plusJakartaSans(fontSize: 13.5, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Batal',
              style: GoogleFonts.plusJakartaSans(color: Colors.grey[700]),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF518427),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Pulihkan Sekarang'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final result = await backupService.restoreFromCloud(overwriteLocal: false);
    if (!mounted) return;

    setState(() {
      _statusMessage = result.message;
      _statusIsError = !result.success;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor: result.success ? const Color(0xFF518427) : const Color(0xFFDC2626),
      ),
    );
  }

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return 'Belum pernah dicadangkan';
    return '${DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(dt.toLocal())} WIB';
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 KB';
    if (bytes < 1024) return '$bytes B';
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }

  @override
  Widget build(BuildContext context) {
    final backupService = context.watch<BackupService>();
    final isLoggedIn = backupService.isLoggedIn;
    final lastTime = backupService.lastBackupAt ?? _cloudMeta?.lastBackupAt;
    final displayBytes = backupService.lastBackupBytes > 0
        ? backupService.lastBackupBytes
        : (_cloudMeta?.approxBytes ?? 0);
    final displayKeys = backupService.lastBackupKeys > 0
        ? backupService.lastBackupKeys
        : (_cloudMeta?.totalKeys ?? 0);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F6EE),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F6EE),
        elevation: 0,
        scrolledUnderElevation: 0,
        leadingWidth: 56,
        leading: const Padding(
          padding: EdgeInsets.only(left: 10),
          child: CustomBackButton(isLightBackground: true),
        ),
        title: Text(
          'Backup & Sinkronisasi',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF2E5714),
          ),
        ),
        actions: [
          if (isLoggedIn)
            IconButton(
              onPressed: _isCheckingCloud ? null : _refreshCloudInfo,
              icon: const Icon(Icons.refresh_rounded, color: Color(0xFF2E5714)),
              tooltip: 'Periksa Cloud Backup',
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            if (!isLoggedIn)
              _buildLoginRequiredCard(context)
            else ...[
              // Banner jika ditemukan backup cloud saat lokal belum pernah backup
              if (_cloudMeta != null &&
                  _cloudMeta!.exists &&
                  backupService.lastBackupAt == null &&
                  !backupService.isBusy)
                _buildCloudFoundBanner(),

              // Kartu Status Utama
              _buildStatusCard(
                backupService: backupService,
                lastTime: lastTime,
                displayKeys: displayKeys,
                displayBytes: displayBytes,
              ),
              const SizedBox(height: 16),

              // Banner pesan hasil operasi terakhir
              if (_statusMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _statusIsError
                        ? const Color(0xFFFEF2F2)
                        : const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _statusIsError
                          ? const Color(0xFFFECACA)
                          : const Color(0xFFBBF7D0),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _statusIsError
                            ? Icons.error_outline_rounded
                            : Icons.check_circle_outline_rounded,
                        color: _statusIsError
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF16A34A),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _statusMessage!,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _statusIsError
                                ? const Color(0xFF991B1B)
                                : const Color(0xFF166534),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Pengaturan Auto-Backup
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE8ECE4)),
                ),
                child: SwitchListTile(
                  value: backupService.autoBackupEnabled,
                  onChanged: backupService.isBusy
                      ? null
                      : (val) => backupService.setAutoBackupEnabled(val),
                  activeColor: const Color(0xFF518427),
                  secondary: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF2E3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.autorenew_rounded,
                      color: Color(0xFF518427),
                    ),
                  ),
                  title: Text(
                    'Backup Otomatis',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E3710),
                    ),
                  ),
                  subtitle: Text(
                    'Cadangkan perubahan penting secara otomatis dan hemat kuota.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11.5,
                      color: const Color(0xFF75856B),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Tombol Aksi Backup & Pulihkan Data
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: backupService.isBusy ? null : _handleBackupNow,
                  icon: backupService.isBackingUp
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.cloud_upload_rounded, size: 20),
                  label: Text(
                    backupService.isBackingUp
                        ? 'Sedang Mencadangkan...'
                        : 'Backup Sekarang',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF518427),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: backupService.isBusy ? null : _handleRestorePressed,
                  icon: backupService.isRestoring
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF518427),
                          ),
                        )
                      : const Icon(Icons.cloud_download_rounded, size: 20),
                  label: Text(
                    backupService.isRestoring
                        ? 'Sedang Memulihkan...'
                        : 'Pulihkan Data',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF518427),
                    side: const BorderSide(color: Color(0xFF518427), width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Rincian Data yang Dicadangkan
              _buildCoveredDataInfoCard(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLoginRequiredCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8ECE4)),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2E3),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.cloud_off_rounded,
              color: Color(0xFF518427),
              size: 32,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Login Diperlukan',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1E3710),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Untuk menjaga keamanan data ibadah Anda, fitur Backup & Sinkronisasi ke Cloud Firestore hanya tersedia bagi pengguna yang sudah login.',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: const Color(0xFF6B7280),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (authCtx) => AuthScreen(
                      isRegisterInitial: false,
                      onSuccess: () {
                        Navigator.pop(authCtx);
                        _refreshCloudInfo();
                      },
                    ),
                  ),
                ).then((_) => _refreshCloudInfo());
              },
              icon: const Icon(Icons.login_rounded, size: 18),
              label: Text(
                'Login Sekarang',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF518427),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCloudFoundBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF7E0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF518427).withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_done_rounded, color: Color(0xFF518427), size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Backup cloud ditemukan (${_cloudMeta!.totalKeys} item). Ketuk "Pulihkan Data" untuk mengembalikan progres Anda.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1E3710),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard({
    required BackupService backupService,
    required DateTime? lastTime,
    required int displayKeys,
    required int displayBytes,
  }) {
    final String statusLabel;
    final Color statusColor;
    if (backupService.isBackingUp) {
      statusLabel = 'Sedang Mencadangkan...';
      statusColor = const Color(0xFF518427);
    } else if (backupService.isRestoring) {
      statusLabel = 'Sedang Memulihkan...';
      statusColor = const Color(0xFF518427);
    } else if (!_isOnline) {
      statusLabel = 'Offline (Antrean Tertunda)';
      statusColor = const Color(0xFFD97706);
    } else if (backupService.hasPendingSync) {
      statusLabel = 'Menunggu Sinkronisasi';
      statusColor = const Color(0xFFD97706);
    } else if (lastTime != null) {
      statusLabel = 'Tersinkron';
      statusColor = const Color(0xFF16A34A);
    } else {
      statusLabel = 'Belum Pernah Backup';
      statusColor = const Color(0xFF6B7280);
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8ECE4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2E3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.cloud_sync_rounded,
                  color: Color(0xFF518427),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Status Backup Cloud',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1E3710),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusLabel,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (_isCheckingCloud)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF518427),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFF0F2EB)),
          const SizedBox(height: 12),
          _buildInfoRow(
            'Akun Firebase',
            backupService.currentUserEmail ?? backupService.currentUid ?? '-',
          ),
          const SizedBox(height: 8),
          _buildInfoRow(
            'Koneksi Firebase',
            _isOnline ? 'Terhubung (Firestore Spark)' : 'Offline (Mode Lokal)',
          ),
          const SizedBox(height: 8),
          _buildInfoRow('Backup Terakhir', _formatDateTime(lastTime)),
          const SizedBox(height: 8),
          _buildInfoRow(
            'Data Dicadangkan',
            displayKeys > 0
                ? '$displayKeys item (${_formatBytes(displayBytes)})'
                : 'Belum ada data di cloud',
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12.5,
            color: const Color(0xFF75856B),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1E3710),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCoveredDataInfoCard() {
    const items = [
      'Habit harian, custom habit, poin, XP, level, streak & lencana',
      'Bookmark Al-Qur\'an, tilawah, sesi terakhir, hafalan & pengaturan baca',
      'Target puasa, jadwal puasa custom & pengingat sahur/buka',
      'Kostum, aksesoris, poin & level persahabatan maskot',
      'Dzikir, doa favorit, notifikasi, preferensi aplikasi & komunitas lokal',
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8ECE4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Data yang Dilindungi',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1E3710),
            ),
          ),
          const SizedBox(height: 10),
          ...items.map(
            (text) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.check_circle_rounded,
                      size: 15,
                      color: Color(0xFF518427),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      text,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: const Color(0xFF4B5563),
                        height: 1.35,
                      ),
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
}
