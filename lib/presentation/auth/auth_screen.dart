import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:intl_phone_field/country_picker_dialog.dart';
import '../../providers/habit_provider.dart';
import '../../services/auth_service.dart';
import '../../services/backup_service.dart';
import '../../core/utils/firebase_guard.dart';
import '../../services/storage_service.dart';
import '../shell/main_navigation_shell.dart';
import '../splash/animated_splash_screen.dart';
import '../onboarding/onboarding_welcome_screen.dart';
import '../../core/widgets/custom_back_button.dart';

class AuthScreen extends StatefulWidget {
  final bool isRegisterInitial;
  final VoidCallback onSuccess;

  const AuthScreen({
    super.key,
    required this.isRegisterInitial,
    required this.onSuccess,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late bool _isRegister;
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _dobController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  String _completePhoneNumber = '';
  bool _isPhoneValid = true;

  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _isRegister = widget.isRegisterInitial;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final storage = context.read<StorageService>();
        final savedEmail = storage.getUserEmail();
        final savedName = storage.getUserName();
        if (savedEmail.isNotEmpty && savedEmail != 'ahmad.husain@email.com') {
          _emailController.text = savedEmail;
        }
        if (_isRegister && savedName.isNotEmpty && savedName != 'Sahabat Muslim') {
          _nameController.text = savedName;
        }
        // Sisa kata sandi dari versi lama dihapus dari perangkat.
        storage.clearUserPassword();
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _dobController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _navigateToHome() {
    try {
      widget.onSuccess();
    } catch (e) {
      debugPrint('onSuccess callback error: $e');
    }
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainNavigationShell()),
        (route) => false,
      );
    }
  }

  void _navigateToOnboarding() {
    try {
      widget.onSuccess();
    } catch (e) {
      debugPrint('onSuccess callback error: $e');
    }
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (_, __, ___) => const OnboardingWelcomeScreen(),
          transitionsBuilder: (_, animation, __, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
        (route) => false,
      );
    }
  }

  /// After login: check if onboarding was done. If not, go to AI selection.
  void _navigateAfterLogin() {
    final hasOnboarded = context.read<HabitProvider>().hasCompletedOnboarding;
    if (hasOnboarded) {
      _navigateToHome();
    } else {
      _navigateToOnboarding();
    }
  }

  void _handleSubmit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final name = _nameController.text.trim();

    // Validasi input
    if (email.isEmpty) {
      _showErrorSnackBar('Harap masukkan alamat email.');
      return;
    }
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,}$').hasMatch(email)) {
      _showErrorSnackBar('Format email tidak valid.');
      return;
    }
    if (password.isEmpty) {
      _showErrorSnackBar('Harap masukkan kata sandi.');
      return;
    }
    if (password.length < 6) {
      _showErrorSnackBar('Kata sandi minimal 6 karakter.');
      return;
    }
    if (_isRegister && name.isEmpty) {
      _showErrorSnackBar('Harap masukkan nama lengkap Anda.');
      return;
    }
    if (_isRegister && _phoneController.text.trim().isEmpty) {
      _showErrorSnackBar('Harap masukkan nomor telepon Anda.');
      return;
    }
    if (_isRegister && !_isPhoneValid) {
      _showErrorSnackBar(
        'Nomor telepon tidak sesuai dengan format negara yang dipilih.',
      );
      return;
    }

    setState(() => _isLoading = true);
    final authService = context.read<AuthService>();
    final storage = context.read<StorageService>();
    final habitProvider = context.read<HabitProvider>();

    try {
      if (_isRegister) {
        // Akun dibuat di Firebase Authentication; baru lanjut bila berhasil.
        final credential = await authService.registerWithEmailPassword(
          email: email,
          password: password,
          displayName: name,
        );
        await _saveSignedInProfile(
          storage,
          habitProvider,
          name: name,
          email: credential?.user?.email ?? email,
        );
        await storage.setUserPhoneNumber(_completePhoneNumber);
        if (mounted) {
          _showInfoSnackBar('Akun berhasil dibuat. Cek email Anda untuk verifikasi.');
          _navigateToOnboarding();
        }
      } else {
        final credential = await authService.signInWithEmailPassword(
          email: email,
          password: password,
        );
        final user = credential?.user;
        await _saveSignedInProfile(
          storage,
          habitProvider,
          name: user?.displayName ?? '',
          email: user?.email ?? email,
        );
        if (mounted) _navigateAfterLogin();
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) _showErrorSnackBar(_emailAuthErrorMessage(e));
    } catch (e) {
      debugPrint('Auth email error: $e');
      if (mounted) {
        _showErrorSnackBar(
          _isNetworkError(e)
              ? 'Koneksi internet bermasalah. Periksa jaringan Anda.'
              : 'Terjadi kesalahan. Silakan coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Simpan nama & email akun yang berhasil masuk untuk tampilan aplikasi.
  /// Kata sandi tidak pernah disimpan di perangkat.
  Future<void> _saveSignedInProfile(
    StorageService storage,
    HabitProvider habitProvider, {
    required String name,
    required String email,
  }) async {
    // Data di perangkat disesuaikan dengan akun yang masuk: data akun lain
    // dibersihkan dan data akun ini dipulihkan dari cloud.
    final uid = FirebaseGuard.currentUid;
    if (uid != null) {
      await BackupService().prepareLocalDataForUser(uid);
    }
    final displayName =
        name.trim().isNotEmpty
            ? name.trim()
            : (email.contains('@') ? email.split('@').first : 'Sahabat Muslim');
    habitProvider.setUserName(displayName);
    await storage.setUserName(displayName);
    await storage.setUserEmail(email);
    await storage.clearUserPassword();
  }

  bool _isNetworkError(Object e) {
    final str = e.toString();
    return str.contains('network') || str.contains('SocketException');
  }

  String _emailAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Email atau kata sandi salah. Belum punya akun? Pilih Daftar.';
      case 'email-already-in-use':
        return 'Email ini sudah terdaftar. Silakan gunakan menu Masuk.';
      case 'invalid-email':
        return 'Format alamat email tidak valid.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah. Gunakan minimal 6 karakter.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan.';
      case 'operation-not-allowed':
        return 'Masuk dengan email belum diaktifkan di Firebase.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa jaringan Anda.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan gagal. Silakan coba lagi nanti.';
      default:
        return e.message ?? 'Gagal memproses autentikasi (${e.code}).';
    }
  }

  void _showInfoSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(
            fontSize: 13,
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: const Color(0xFF2E7D32),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(
            fontSize: 13,
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: const Color(0xFFD32F2F),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  /// Satu klik untuk daftar maupun masuk: akun Google yang belum pernah
  /// dipakai otomatis dibuatkan akun baru di Firebase.
  void _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    final authService = context.read<AuthService>();
    final storage = context.read<StorageService>();
    final habitProvider = context.read<HabitProvider>();
    try {
      final credential = await authService.signInWithGoogle();

      // Pengguna menutup pemilih akun: bukan error.
      if (credential == null || credential.user == null) return;

      final user = credential.user!;
      await _saveSignedInProfile(
        storage,
        habitProvider,
        name: user.displayName ?? '',
        email: user.email ?? '',
      );
      if (!mounted) return;
      if (credential.additionalUserInfo?.isNewUser ?? false) {
        _showInfoSnackBar('Akun berhasil dibuat dengan Google.');
        _navigateToOnboarding();
      } else {
        _navigateAfterLogin();
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      switch (e.code) {
        case 'network-request-failed':
          _showErrorSnackBar(
            'Koneksi internet bermasalah. Periksa jaringan Anda.',
          );
          break;
        case 'account-exists-with-different-credential':
          _showErrorSnackBar(
            'Email ini sudah terdaftar dengan metode masuk lain.',
          );
          break;
        case 'operation-not-allowed':
          _showErrorSnackBar(
            'Masuk dengan Google belum diaktifkan di Firebase.',
          );
          break;
        case 'missing-google-token':
          _showErrorSnackBar(_googleConfigMessage);
          break;
        default:
          _showErrorSnackBar(
            e.message ?? 'Gagal masuk dengan Google (${e.code}).',
          );
      }
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      if (!mounted) return;
      final str = e.toString();
      if (str.contains('sign_in_canceled') || str.contains('canceled')) {
        return;
      } else if (_isNetworkError(e)) {
        _showErrorSnackBar(
          'Koneksi internet bermasalah. Periksa jaringan Anda.',
        );
      } else if (str.contains('ApiException: 10') ||
          str.contains('sign_in_failed')) {
        // DEVELOPER_ERROR: SHA-1 perangkat build ini belum terdaftar di Firebase.
        _showErrorSnackBar(_googleConfigMessage);
      } else {
        _showErrorSnackBar('Gagal masuk dengan Google. Silakan coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  static const String _googleConfigMessage =
      'Masuk dengan Google belum siap di build ini: SHA-1 aplikasi belum '
      'terdaftar di Firebase. Gunakan email dulu atau hubungi pengembang.';

  void _handleForgotPassword() {
    final emailTextController = TextEditingController(text: _emailController.text.trim());
    bool isSendingReset = false;

    showDialog(
      context: context,
      barrierDismissible: !isSendingReset,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: const Color(0xFFF9FAF8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF518427).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.lock_reset_rounded, color: Color(0xFF518427), size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Lupa Kata Sandi?',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                      color: const Color(0xFF2E531C),
                    ),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Masukkan email terdaftar Anda. Kami akan mengirimkan tautan untuk membuat kata sandi baru.',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    color: const Color(0xFF4A6836),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFE2E4D5),
                      width: 1.2,
                    ),
                  ),
                  child: TextField(
                    controller: emailTextController,
                    keyboardType: TextInputType.emailAddress,
                    autofocus: true,
                    enabled: !isSendingReset,
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF2D3C21),
                    ),
                    decoration: InputDecoration(
                      hintText: 'nama@email.com',
                      hintStyle: GoogleFonts.inter(fontSize: 13, color: Colors.grey.shade400),
                      prefixIcon: const Icon(Icons.email_outlined, color: Color(0xFF9EAA91), size: 20),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: isSendingReset ? null : () => Navigator.pop(ctx),
                child: Text(
                  'Batal',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF518427),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                ),
                onPressed: isSendingReset
                    ? null
                    : () async {
                        final inputEmail = emailTextController.text.trim();
                        if (inputEmail.isEmpty) {
                          _showErrorSnackBar('Harap masukkan alamat email.');
                          return;
                        }
                        if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(inputEmail)) {
                          _showErrorSnackBar('Format email tidak valid.');
                          return;
                        }

                        setDialogState(() => isSendingReset = true);

                        try {
                          await context.read<AuthService>().sendPasswordResetEmail(inputEmail);
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            _showInfoSnackBar('Tautan reset kata sandi telah dikirim ke $inputEmail. Silakan periksa kotak masuk atau spam email Anda.');
                          }
                        } on FirebaseAuthException catch (e) {
                          setDialogState(() => isSendingReset = false);
                          String errorMsg;
                          switch (e.code) {
                            case 'user-not-found':
                              errorMsg = 'Email tidak terdaftar di sistem Muslim Habit.';
                              break;
                            case 'invalid-email':
                              errorMsg = 'Format email tidak valid.';
                              break;
                            case 'network-request-failed':
                              errorMsg = 'Koneksi internet bermasalah. Periksa jaringan Anda.';
                              break;
                            case 'too-many-requests':
                              errorMsg = 'Terlalu banyak permintaan. Silakan tunggu beberapa saat lagi.';
                              break;
                            default:
                              errorMsg = 'Gagal mengirim email reset (${e.message ?? e.code}).';
                          }
                          _showErrorSnackBar(errorMsg);
                        } catch (e) {
                          setDialogState(() => isSendingReset = false);
                          _showErrorSnackBar('Terjadi kendala saat mengirim email reset.');
                        }
                      },
                child: isSendingReset
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(
                        'Kirim Link Reset',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2006, 3, 18),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF557C2B),
              onPrimary: Colors.white,
              surface: Color(0xFFF9F8F2),
              onSurface: Color(0xFF2D3C21),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      final day = picked.day.toString().padLeft(2, '0');
      final month = picked.month.toString().padLeft(2, '0');
      setState(() {
        _dobController.text = '$day/$month/${picked.year}';
      });
    }
  }

  void _handleBackNavigation() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      // Jika halaman Auth merupakan root stack, arahkan kembali ke Welcome/Splash Screen
      // agar tidak pernah terjadi layar hitam (black screen)
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AnimatedSplashScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFFF9F8F2);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackNavigation();
      },
      child: Scaffold(
        backgroundColor: bgColor,
        body: SafeArea(
          child: Stack(
            children: [
              // Peeking Camel Mascot at Top-Right
              Positioned(
                top: -10,
                right: -20,
                child: Image.asset(
                  'assets/images/mascot2.png',
                  width: 200,
                  height: 200,
                  fit: BoxFit.contain,
                  alignment: Alignment.topRight,
                ),
              ),

              // Main Scrollable Content
              Column(
                children: [
                  // Top Navigation Bar with Back Button
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: Row(
                      children: [
                        CustomBackButton(
                          isLightBackground: true,
                          onTap: _handleBackNavigation,
                        ),
                      ],
                    ),
                  ),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      28,
                      0,
                      28,
                      MediaQuery.of(context).padding.bottom > 0
                          ? MediaQuery.of(context).padding.bottom + 24
                          : 28,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Header Titles
                        _buildHeader(),
                        const SizedBox(height: 24),

                        // Form Fields
                        if (_isRegister) ..._buildSignUpFields() else ..._buildLoginFields(),

                        const SizedBox(height: 22),

                        // Main Action Button (Buat Akun / Masuk)
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _handleSubmit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF518427),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  )
                                : Center(
                                    child: Text(
                                      _isRegister ? 'Buat Akun' : 'Masuk',
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.inter(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                        height: 1.0,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Switch between Sign Up & Login
                        Center(
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _isRegister = !_isRegister;
                              });
                            },
                            child: Text.rich(
                              TextSpan(
                                text: _isRegister ? 'Sudah punya akun? ' : 'Belum punya akun? ',
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: const Color(0xFF3F5E28),
                                  fontWeight: FontWeight.w400,
                                ),
                                children: [
                                  TextSpan(
                                    text: _isRegister ? 'Masuk' : 'Daftar',
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF2E531C),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 26),

                        // Atau lanjut dengan akun Google (sekali klik)
                        _buildOrDivider(_isRegister ? 'Atau daftar dengan' : 'Atau masuk dengan'),
                        const SizedBox(height: 20),
                        Center(child: _buildGoogleSignInButton()),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.only(right: 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _isRegister ? 'Buat akun' : 'Masuk ke\nAkun',
            style: GoogleFonts.balooTammudu2(
              fontSize: _isRegister ? 32 : 36,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF2E531C),
              height: 1.15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _isRegister
                ? 'Masukkan data Anda untuk membuat akun'
                : 'Silakan masuk untuk melanjutkan',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF4A6836),
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildSignUpFields() {
    return [
      // Nama Lengkap
      _buildInputField(
        label: 'Nama Lengkap',
        controller: _nameController,
        hintText: 'Nama lengkap Anda',
      ),
      const SizedBox(height: 14),

      // Email
      _buildInputField(
        label: 'Email',
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        hintText: 'nama@email.com',
      ),
      const SizedBox(height: 14),

      // Tanggal Lahir
      _buildInputField(
        label: 'Tanggal Lahir',
        controller: _dobController,
        hintText: 'DD/MM/YYYY',
        readOnly: true,
        onTap: _pickDate,
        suffixIcon: const Icon(
          Icons.calendar_today_outlined,
          color: Color(0xFF9EAA91),
          size: 18,
        ),
      ),
      const SizedBox(height: 14),

      // Nomor Telepon with Country Code
      _buildPhoneInputField(),
      const SizedBox(height: 14),

      // Password
      _buildInputField(
        label: 'Password',
        controller: _passwordController,
        hintText: 'Minimal 6 karakter',
        obscureText: _obscurePassword,
        suffixIcon: IconButton(
          icon: Icon(
            _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            color: const Color(0xFF9EAA91),
            size: 20,
          ),
          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
        ),
      ),
    ];
  }

  List<Widget> _buildLoginFields() {
    return [
      // Email
      _buildInputField(
        label: 'Email',
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        hintText: 'nama@email.com',
      ),
      const SizedBox(height: 16),

      // Password
      _buildInputField(
        label: 'Password',
        controller: _passwordController,
        hintText: 'Minimal 6 karakter',
        obscureText: _obscurePassword,
        suffixIcon: IconButton(
          icon: Icon(
            _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            color: const Color(0xFF9EAA91),
            size: 20,
          ),
          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
        ),
      ),
      const SizedBox(height: 14),

      // Remember Me & Forgot Password Row
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Remember Me Checkbox
          GestureDetector(
            onTap: () => setState(() => _rememberMe = !_rememberMe),
            child: Row(
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: _rememberMe ? const Color(0xFF557C2B) : Colors.white,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: _rememberMe ? const Color(0xFF557C2B) : const Color(0xFF3F5E28),
                      width: 1.5,
                    ),
                  ),
                  child: _rememberMe
                      ? const Icon(Icons.check, size: 13, color: Colors.white)
                      : null,
                ),
                const SizedBox(width: 8),
                Text(
                  'Ingat saya',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF3F5E28),
                  ),
                ),
              ],
            ),
          ),

          // Forgot Password Link
          GestureDetector(
            onTap: _handleForgotPassword,
            child: Text(
              'Lupa kata sandi?',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF3F5E28),
              ),
            ),
          ),
        ],
      ),
    ];
  }

  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    bool readOnly = false,
    VoidCallback? onTap,
    Widget? suffixIcon,
    String? hintText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF3F5E28),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 50,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFE2E4D5),
              width: 1.2,
            ),
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            obscureText: obscureText,
            readOnly: readOnly,
            onTap: onTap,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF2D3C21),
            ),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              border: InputBorder.none,
              suffixIcon: suffixIcon,
              hintText: hintText,
              hintStyle: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: const Color(0xFFB0B8A5),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPhoneInputField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Nomor Telepon',
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF3F5E28),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFE2E4D5),
              width: 1.2,
            ),
          ),
          child: IntlPhoneField(
            controller: _phoneController,
            initialCountryCode: 'ID',
            dropdownIconPosition: IconPosition.trailing,
            dropdownIcon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: Color(0xFF5E6B52),
              size: 18,
            ),
            flagsButtonPadding: const EdgeInsets.only(left: 12, right: 8),
            flagsButtonMargin: EdgeInsets.zero,
            showDropdownIcon: true,
            disableLengthCheck: true,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF2D3C21),
            ),
            dropdownTextStyle: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF2D3C21),
            ),
            pickerDialogStyle: PickerDialogStyle(
              backgroundColor: const Color(0xFFF9FAF8),
              countryCodeStyle: GoogleFonts.inter(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF2E531C),
              ),
              countryNameStyle: GoogleFonts.inter(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF1F2937),
              ),
              searchFieldInputDecoration: InputDecoration(
                hintText: 'Cari negara...',
                hintStyle: GoogleFonts.inter(fontSize: 13, color: Colors.grey.shade400),
                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF518427)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFD6DEC9)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF518427), width: 1.5),
                ),
              ),
            ),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
              border: InputBorder.none,
              hintText: '812-3456-7890',
              hintStyle: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: const Color(0xFFB0B8A5),
              ),
            ),
            onChanged: (phone) {
              _completePhoneNumber = phone.completeNumber;
              try {
                _isPhoneValid = phone.isValidNumber();
              } catch (_) {
                _isPhoneValid = phone.number.length >= 7;
              }
            },
            onCountryChanged: (country) {
              try {
                final number = _phoneController.text.trim();
                _completePhoneNumber = '+${country.dialCode}$number';
              } catch (_) {}
            },
          ),
        ),
      ],
    );
  }

  Widget _buildOrDivider(String label) {
    return Row(
      children: [
        const Expanded(child: Divider(color: Color(0xFF768E63), thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF4A6836),
            ),
          ),
        ),
        const Expanded(child: Divider(color: Color(0xFF768E63), thickness: 1)),
      ],
    );
  }

  Widget _buildGoogleSignInButton() {
    return Semantics(
      button: true,
      label: _isRegister ? 'Daftar dengan Google' : 'Masuk dengan Google',
      child: InkWell(
        onTap: _isLoading ? null : _handleGoogleSignIn,
        customBorder: const CircleBorder(),
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFDADCE0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: const SizedBox(
            width: 26,
            height: 26,
            child: CustomPaint(painter: _GoogleLogoPainter()),
          ),
        ),
      ),
    );
  }
}

/// Logo "G" Google empat warna, digambar langsung agar tidak perlu aset.
class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  static const _blue = Color(0xFF4285F4);
  static const _red = Color(0xFFEA4335);
  static const _yellow = Color(0xFFFBBC05);
  static const _green = Color(0xFF34A853);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.2;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    Paint arc(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    const deg = 3.141592653589793 / 180;
    // Sudut 0 = kanan, searah jarum jam.
    canvas.drawArc(rect, -40 * deg, -100 * deg, false, arc(_red)); // atas
    canvas.drawArc(rect, -140 * deg, -90 * deg, false, arc(_yellow)); // kiri
    canvas.drawArc(rect, 130 * deg, -95 * deg, false, arc(_green)); // bawah
    canvas.drawArc(rect, 35 * deg, -35 * deg, false, arc(_blue)); // kanan bawah

    // Batang horizontal biru
    final barPaint = Paint()..color = _blue;
    canvas.drawRect(
      Rect.fromLTRB(
        size.width * 0.5,
        size.height * 0.5 - stroke / 2,
        size.width - stroke / 2 + stroke / 2,
        size.height * 0.5 + stroke / 2,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
