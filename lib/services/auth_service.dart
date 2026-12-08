import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/project_models.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static bool _googleInitialized = false;

  static AppUser? _mapFirebaseUser(User? user) {
    if (user == null) return null;
    return AppUser(
      id: user.uid,
      displayName: (user.displayName != null && user.displayName!.isNotEmpty)
          ? user.displayName!
          : (user.email?.split('@').first ?? 'Pengguna KontrakGuard'),
      email: user.email ?? '',
      photoUrl: user.photoURL,
    );
  }

  /// Cek sesi aktif (hanya masuk otomatis jika email sudah terverifikasi)
  static Future<AppUser?> getCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    await user.reload();
    final refreshed = _auth.currentUser;
    if (refreshed != null && refreshed.emailVerified) {
      return _mapFirebaseUser(refreshed);
    }
    return null;
  }

  /// 1. LOGIN GOOGLE OTOMATIS (Pemilih Akun Perangkat di Android & Popup di Web)
  static Future<AppUser?> signInWithGoogle() async {
    if (kIsWeb) {
      final provider = GoogleAuthProvider()
        ..addScope('email')
        ..addScope('profile')
        ..setCustomParameters({'prompt': 'select_account'});
      final userCred = await _auth.signInWithPopup(provider);
      return _mapFirebaseUser(userCred.user);
    } else {
      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize();
        _googleInitialized = true;
      }
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: ['email', 'profile'],
      );
      final idToken = account.authentication.idToken;
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final userCred = await _auth.signInWithCredential(credential);
      return _mapFirebaseUser(userCred.user);
    }
  }

  /// 2. LOGIN FACEBOOK
  static Future<AppUser?> signInWithFacebook() async {
    final provider = FacebookAuthProvider();
    final userCred = kIsWeb
        ? await _auth.signInWithPopup(provider)
        : await _auth.signInWithProvider(provider);
    return _mapFirebaseUser(userCred.user);
  }

  /// 3. LOGIN APPLE
  static Future<AppUser?> signInWithApple() async {
    final provider = AppleAuthProvider()
      ..addScope('email')
      ..addScope('name');
    final userCred = kIsWeb
        ? await _auth.signInWithPopup(provider)
        : await _auth.signInWithProvider(provider);
    return _mapFirebaseUser(userCred.user);
  }

  /// 4. DAFTAR AKUN BARU + KIRIM EMAIL VERIFIKASI ASLI
  static Future<User> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final userCred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = userCred.user!;
    await user.updateDisplayName(fullName.trim());
    await user.sendEmailVerification();
    return user;
  }

  /// 5. MASUK DENGAN EMAIL & KATA SANDI
  static Future<User> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final userCred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return userCred.user!;
  }

  static Future<bool> checkIsEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  static Future<void> resendVerificationEmail() async {
    await _auth.currentUser?.sendEmailVerification();
  }

  static AppUser? getCurrentMappedUser() => _mapFirebaseUser(_auth.currentUser);

  static Future<void> signOut() async {
    try {
      if (!kIsWeb && _googleInitialized) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {}
    await _auth.signOut();
  }
}