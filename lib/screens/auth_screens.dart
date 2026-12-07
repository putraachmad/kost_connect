import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../auth_provider.dart';
import '../utils.dart';

/// Latar gradient dengan gelembung yang melayang pelan.
class AuthBackground extends StatelessWidget {
  final Widget child;
  const AuthBackground({super.key, required this.child});

  Widget _blob({double? top, double? left, double? right, double? bottom, required double size, required int ms}) {
    return Positioned(
      top: top,
      left: left,
      right: right,
      bottom: bottom,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.08)),
      )
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .moveY(begin: -16, end: 16, duration: Duration(milliseconds: ms), curve: Curves.easeInOut),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF312E81), kPrimary, kViolet],
          ),
        ),
      ),
      _blob(top: -60, left: -50, size: 230, ms: 3200),
      _blob(top: 170, right: -80, size: 210, ms: 4200),
      _blob(bottom: -60, left: 30, size: 190, ms: 3700),
      SafeArea(child: child),
    ]);
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  late final AnimationController _shake =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
  bool _busy = false;
  bool _hide = true;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    _shake.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) {
      _shake.forward(from: 0);
      return;
    }
    setState(() => _busy = true);
    try {
      await context.read<AuthProvider>().login(_email.text.trim(), _pass.text);
    } catch (e) {
      _shake.forward(from: 0);
      if (mounted) snack(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _fill(String email) {
    setState(() {
      _email.text = email;
      _pass.text = 'password';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AuthBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Hero(tag: 'logo', child: AppLogo(size: 84)),
              const SizedBox(height: 18),
              const Text('KostConnect',
                      style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800))
                  .animate()
                  .fadeIn(delay: 150.ms)
                  .slideY(begin: 0.3, end: 0),
              Text('Informasi dan pemesanan kamar kos', style: TextStyle(color: Colors.white.withValues(alpha: 0.85)))
                  .animate()
                  .fadeIn(delay: 250.ms),
              const SizedBox(height: 28),
              AnimatedBuilder(
                animation: _shake,
                builder: (_, child) => Transform.translate(
                  offset: Offset(math.sin(_shake.value * math.pi * 6) * 10 * (1 - _shake.value), 0),
                  child: child,
                ),
                child: AppCard(
                  radius: 28,
                  padding: const EdgeInsets.all(22),
                  child: Form(
                    key: _form,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Selamat datang',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800))
                          .enter(0),
                      const Text('Masuk untuk melanjutkan').enter(1),
                      const SizedBox(height: 18),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: fieldDec(context, 'Email', icon: Icons.alternate_email_rounded),
                        validator: (v) => (v == null || !v.contains('@')) ? 'Masukkan email yang valid' : null,
                      ).enter(2),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _pass,
                        obscureText: _hide,
                        decoration: fieldDec(
                          context,
                          'Password',
                          icon: Icons.lock_outline_rounded,
                          suffix: IconButton(
                            icon: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 250),
                              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                              child: Icon(_hide ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                                  key: ValueKey(_hide)),
                            ),
                            onPressed: () => setState(() => _hide = !_hide),
                          ),
                        ),
                        validator: (v) => (v == null || v.isEmpty) ? 'Password wajib diisi' : null,
                      ).enter(3),
                      const SizedBox(height: 20),
                      GradientButton(label: 'Masuk', icon: Icons.login_rounded, loading: _busy, onPressed: _submit)
                          .enter(4),
                      const SizedBox(height: 14),
                      Center(
                        child: Wrap(spacing: 8, children: [
                          ActionChip(
                            avatar: const Icon(Icons.admin_panel_settings_outlined, size: 16),
                            label: const Text('Akun Admin'),
                            onPressed: () => _fill('admin@kostconnect.test'),
                          ),
                          ActionChip(
                            avatar: const Icon(Icons.person_outline_rounded, size: 16),
                            label: const Text('Akun User'),
                            onPressed: () => _fill('user@kostconnect.test'),
                          ),
                        ]),
                      ).enter(5),
                    ]),
                  ),
                ),
              ).animate().fadeIn(delay: 300.ms, duration: 500.ms).slideY(begin: 0.15, end: 0, curve: Curves.easeOutCubic),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => pushPage(context, const RegisterScreen()),
                child: const Text('Belum punya akun? Registrasi',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              ).animate().fadeIn(delay: 700.ms),
            ]),
          ),
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _telp = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _telp.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<AuthProvider>().register({
        'nama_lengkap': _nama.text.trim(),
        'email': _email.text.trim(),
        'no_telepon': _telp.text.trim(),
        'password': _pass.text,
      });
      nav.pop();
      messenger.showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: const Text('Registrasi berhasil, silakan login.'),
      ));
    } catch (e) {
      if (mounted) snack(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AuthBackground(
        child: Column(children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(children: [
                const Hero(tag: 'logo', child: AppLogo(size: 64)),
                const SizedBox(height: 16),
                const Text('Buat Akun Baru',
                        style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800))
                    .animate()
                    .fadeIn(delay: 150.ms)
                    .slideY(begin: 0.3, end: 0),
                const SizedBox(height: 22),
                AppCard(
                  radius: 28,
                  padding: const EdgeInsets.all(22),
                  child: Form(
                    key: _form,
                    child: Column(children: [
                      TextFormField(
                        controller: _nama,
                        textCapitalization: TextCapitalization.words,
                        decoration: fieldDec(context, 'Nama lengkap', icon: Icons.person_outline_rounded),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
                      ).enter(0),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: fieldDec(context, 'Email', icon: Icons.alternate_email_rounded),
                        validator: (v) => (v == null || !v.contains('@')) ? 'Masukkan email yang valid' : null,
                      ).enter(1),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _telp,
                        keyboardType: TextInputType.phone,
                        decoration: fieldDec(context, 'No. telepon / WhatsApp', icon: Icons.phone_outlined),
                        validator: (v) => (v == null || v.trim().length < 8) ? 'Nomor telepon tidak valid' : null,
                      ).enter(2),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _pass,
                        obscureText: true,
                        decoration: fieldDec(context, 'Password (min. 6 karakter)', icon: Icons.lock_outline_rounded),
                        validator: (v) => (v == null || v.length < 6) ? 'Password minimal 6 karakter' : null,
                      ).enter(3),
                      const SizedBox(height: 22),
                      GradientButton(label: 'Daftar', icon: Icons.person_add_alt_1_rounded, loading: _busy, onPressed: _submit)
                          .enter(4),
                    ]),
                  ),
                ).animate().fadeIn(delay: 250.ms, duration: 500.ms).slideY(begin: 0.12, end: 0),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
