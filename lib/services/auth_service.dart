import 'package:firebase_auth/firebase_auth.dart';

import 'catalog_repository.dart';

/// Lapisan layanan autentikasi: seluruh akses FirebaseAuth terpusat di sini.
class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<void> signIn({required String email, required String password}) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> signOut() => _auth.signOut();

  Future<UserCredential> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user!;
    await user.updateDisplayName(name.trim());
    // Dokumen profil menyimpan peran; aturan keamanan hanya mengizinkan
    // pembuatan dokumen milik sendiri dengan peran 'pelanggan'.
    await ProfileService.create(user.uid, {
      'name': name.trim(),
      'email': email.trim(),
      'role': 'pelanggan',
    });
    return credential;
  }

  /// Menerjemahkan kode FirebaseAuthException menjadi pesan ramah pengguna.
  static String messageFor(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'Format email tidak valid.';
        case 'user-not-found':
          return 'Akun tidak ditemukan.';
        case 'wrong-password':
        case 'invalid-credential':
          return 'Kata sandi salah. Coba lagi.';
        case 'weak-password':
          return 'Kata sandi minimal 6 karakter.';
        case 'email-already-in-use':
          return 'Email sudah terdaftar.';
        case 'missing-password':
          return 'Kata sandi wajib diisi.';
        case 'network-request-failed':
          return 'Jaringan bermasalah. Periksa koneksi.';
        default:
          return 'Gagal memproses (${error.code}).';
      }
    }
    return 'Terjadi kesalahan. Coba lagi.';
  }
}
