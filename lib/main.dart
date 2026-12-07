import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import 'auth_provider.dart';
import 'screens/auth_screens.dart';
import 'screens/home_shell.dart';
import 'theme.dart';
import 'utils.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final auth = AuthProvider();
  await auth.init();
  runApp(ChangeNotifierProvider.value(value: auth, child: const KostConnectApp()));
}

class KostConnectApp extends StatelessWidget {
  const KostConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KostConnect',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: const SplashGate(),
    );
  }
}

/// Splash beranimasi, lalu masuk ke Login atau Beranda sesuai status login.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key});

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 700),
      switchInCurve: Curves.easeOut,
      child: _ready
          ? Consumer<AuthProvider>(
              key: const ValueKey('app'),
              builder: (_, auth, __) => AnimatedSwitcher(
                duration: const Duration(milliseconds: 600),
                child: auth.isLoggedIn
                    ? const HomeShell(key: ValueKey('home'))
                    : const LoginScreen(key: ValueKey('login')),
              ),
            )
          : const _Splash(key: ValueKey('splash')),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF312E81), kPrimary, kViolet],
          ),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Hero(tag: 'logo', child: AppLogo(size: 110))
              .animate()
              .scale(duration: 900.ms, curve: Curves.elasticOut)
              .then(delay: 100.ms)
              .shimmer(duration: 1200.ms, color: kTeal.withValues(alpha: 0.5)),
          const SizedBox(height: 28),
          const Text('KostConnect',
                  style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -0.5))
              .animate()
              .fadeIn(delay: 400.ms, duration: 600.ms)
              .slideY(begin: 0.4, end: 0, curve: Curves.easeOutCubic),
          const SizedBox(height: 8),
          Text('Temukan kos impianmu, pesan dengan mudah',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 14))
              .animate()
              .fadeIn(delay: 700.ms, duration: 600.ms),
          const SizedBox(height: 56),
          SizedBox(
            width: 120,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: const LinearProgressIndicator(
                minHeight: 4,
                color: Colors.white,
                backgroundColor: Colors.white24,
              ),
            ),
          ).animate().fadeIn(delay: 900.ms),
        ]),
      ),
    );
  }
}
