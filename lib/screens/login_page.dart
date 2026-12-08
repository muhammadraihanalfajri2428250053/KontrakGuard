import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/project_models.dart';
import '../services/auth_service.dart';
import 'project_list_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _isRegisterMode = false;
  bool _isLoading = false;
  bool _obscurePass = true;

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade700,
      ),
    );
  }

  void _goToHome(AppUser user) {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => ProjectListPage(currentUser: user)),
    );
  }

  Future<void> _handleSocialLogin(
    Future<AppUser?> Function() providerFn,
    String providerName,
  ) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      final user = await providerFn();
      if (user != null) {
        _goToHome(user);
      }
    } on GoogleSignInException catch (e) {
      if (e.code != GoogleSignInExceptionCode.canceled) {
        _showError('Login Google gagal: ${e.description ?? e.code.name}');
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'operation-not-allowed') {
        _showError(
          'Login $providerName belum diaktifkan di Firebase Console (Authentication -> Sign-in method).',
        );
      } else if (e.code != 'popup-closed-by-user' &&
          e.code != 'cancelled-popup-request') {
        _showError(e.message ?? 'Gagal masuk dengan $providerName.');
      }
    } catch (e) {
      _showError('Terjadi kendala saat menghubungkan $providerName: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleEmailSubmit() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    final name = _nameCtrl.text.trim();

    if (email.isEmpty || pass.length < 6) {
      _showError('Masukkan email valid dan kata sandi minimal 6 karakter.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      if (_isRegisterMode) {
        if (name.isEmpty) {
          _showError('Nama lengkap wajib diisi untuk pendaftaran.');
          setState(() => _isLoading = false);
          return;
        }
        final user = await AuthService.registerWithEmail(
          fullName: name,
          email: email,
          password: pass,
        );
        if (mounted) _showEmailVerificationDialog(user.email ?? email);
      } else {
        final user = await AuthService.signInWithEmail(
          email: email,
          password: pass,
        );
        if (!user.emailVerified) {
          await AuthService.resendVerificationEmail();
          if (mounted) _showEmailVerificationDialog(user.email ?? email);
        } else {
          final appUser = AuthService.getCurrentMappedUser();
          if (appUser != null) _goToHome(appUser);
        }
      }
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? 'Autentikasi email gagal.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showEmailVerificationDialog(String email) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.mark_email_unread, color: Color(0xFF1D4ED8)),
            SizedBox(width: 8),
            Expanded(child: Text('Verifikasi Email Anda')),
          ],
        ),
        content: Text(
          'Tautan verifikasi telah dikirim ke:\n$email\n\n'
          'Silakan buka kotak masuk (atau folder Spam) email Anda, klik tautan verifikasi, lalu tekan tombol di bawah.',
          style: const TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await AuthService.resendVerificationEmail();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Tautan verifikasi dikirim ulang.')),
                );
              }
            },
            child: const Text('Kirim Ulang'),
          ),
          FilledButton(
            onPressed: () async {
              final verified = await AuthService.checkIsEmailVerified();
              if (verified) {
                if (ctx.mounted) Navigator.pop(ctx);
                final appUser = AuthService.getCurrentMappedUser();
                if (appUser != null) _goToHome(appUser);
              } else {
                _showError('Email belum terverifikasi. Klik tautan di email Anda terlebih dahulu.');
              }
            },
            child: const Text('Saya Sudah Verifikasi'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(26),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.security_rounded,
                        size: 46,
                        color: Color(0xFF1E3A8A),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'KontrakGuard',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const Text(
                      'Kendali Anggaran (RAB) & Deadline Proyek',
                      style: TextStyle(fontSize: 12.5, color: Colors.black54),
                    ),
                    const SizedBox(height: 22),

                    // TOMBOL GOOGLE (PEMILIH AKUN PERANGKAT OTOMATIS)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _isLoading
                            ? null
                            : () => _handleSocialLogin(
                                  AuthService.signInWithGoogle,
                                  'Google',
                                ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          side: const BorderSide(
                            color: Color(0xFFCBD5E1),
                            width: 1.4,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.red.shade600,
                                shape: BoxShape.circle,
                              ),
                              child: const Text(
                                'G',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              'Lanjutkan dengan Google',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // TOMBOL FACEBOOK & APPLE
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isLoading
                                ? null
                                : () => _handleSocialLogin(
                                      AuthService.signInWithFacebook,
                                      'Facebook',
                                    ),
                            icon: const Icon(
                              Icons.facebook,
                              color: Color(0xFF1877F2),
                              size: 20,
                            ),
                            label: const Text(
                              'Facebook',
                              style: TextStyle(
                                color: Color(0xFF1E293B),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isLoading
                                ? null
                                : () => _handleSocialLogin(
                                      AuthService.signInWithApple,
                                      'Apple',
                                    ),
                            icon: const Icon(
                              Icons.apple,
                              color: Colors.black,
                              size: 21,
                            ),
                            label: const Text(
                              'Apple',
                              style: TextStyle(
                                color: Color(0xFF1E293B),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Row(
                        children: [
                          Expanded(child: Divider()),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              'atau dengan Email',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.black45,
                              ),
                            ),
                          ),
                          Expanded(child: Divider()),
                        ],
                      ),
                    ),

                    if (_isRegisterMode) ...[
                      TextField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nama Lengkap / Direktur',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.person_outline),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Alamat Email',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.email_outlined),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _passCtrl,
                      obscureText: _obscurePass,
                      decoration: InputDecoration(
                        labelText: 'Kata Sandi (Min. 6 Karakter)',
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.lock_outline),
                        isDense: true,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePass
                                ? Icons.visibility_off
                                : Icons.visibility,
                            size: 20,
                          ),
                          onPressed: () =>
                              setState(() => _obscurePass = !_obscurePass),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _isLoading ? null : _handleEmailSubmit,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF1E3A8A),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _isRegisterMode
                                    ? 'Daftar & Kirim Verifikasi Email'
                                    : 'Masuk',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () =>
                          setState(() => _isRegisterMode = !_isRegisterMode),
                      child: Text(
                        _isRegisterMode
                            ? 'Sudah punya akun? Masuk di sini'
                            : 'Belum punya akun? Daftar akun baru',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}