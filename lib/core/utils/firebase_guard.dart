import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// Pengaman akses Firebase.
///
/// `FirebaseAuth.instance` dan `FirebaseFirestore.instance` melempar
/// `[core/no-app]` bila `Firebase.initializeApp()` gagal (mis. konfigurasi
/// tidak ada) atau belum dipanggil (unit test). Fitur lokal tetap harus jalan,
/// jadi akses ke akun pengguna dibuat aman lewat helper ini.
class FirebaseGuard {
  FirebaseGuard._();

  /// `true` bila setidaknya satu Firebase app sudah diinisialisasi.
  static bool get isReady => Firebase.apps.isNotEmpty;

  /// Pengguna yang sedang login, atau `null` bila belum login / Firebase belum siap.
  static User? get currentUser => isReady ? FirebaseAuth.instance.currentUser : null;

  /// UID pengguna yang sedang login, atau `null`.
  static String? get currentUid => currentUser?.uid;
}
