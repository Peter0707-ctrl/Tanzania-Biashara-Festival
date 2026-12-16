import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../state/tbf_store.dart';
import 'login_screen.dart';
import 'main_shell.dart';

/// Instant Typewriter Splash #5: "Biashara Festival" types out immediately on frame 1 without waiting for network.
class SplashScreen extends StatefulWidget {
  final TbfStore store;
  const SplashScreen({super.key, required this.store});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const String _brand = 'Biashara Festival';
  int _charCount = 1;
  bool _showSubtitle = false;
  Timer? _typeTimer;

  @override
  void initState() {
    super.initState();
    _typeTimer = Timer.periodic(const Duration(milliseconds: 52), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_charCount < _brand.length) {
        setState(() => _charCount++);
      } else {
        t.cancel();
        if (!_showSubtitle) {
          setState(() => _showSubtitle = true);
        }
      }
    });
    unawaited(_boot());
  }

  Future<void> _boot() async {
    final initFuture = widget.store.init();
    final animDelay = Future<void>.delayed(const Duration(milliseconds: 1650));
    await Future.wait([initFuture, animDelay]);
    if (!mounted) return;
    final Widget nextScreen = widget.store.isAuthenticated
        ? MainShell(store: widget.store)
        : LoginScreen(store: widget.store, fromLaunch: true);
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, _, _) => nextScreen,
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _typeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final typed = _brand.substring(0, _charCount.clamp(0, _brand.length));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: TbfColors.primary,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: TbfColors.primary,
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  typed,
                  style: TbfTheme.headingStyle(
                    size: 33,
                    weight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                AnimatedOpacity(
                  opacity: _showSubtitle ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 280),
                  child: Text(
                    'TANZANIA BUSINESS FAIR & EXPO',
                    style: TbfTheme.bodyStyle(
                      size: 11.5,
                      weight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.82),
                    ).copyWith(letterSpacing: 1.6),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
