import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'home.dart';

/// Brand introduction shown once when the Flutter app starts.
/// Database loading continues in the existing Provider while this is visible.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 2200);
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _duration);
    _fade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.40, curve: Curves.easeOut),
    );
    _scale = Tween<double>(begin: 0.86, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, 0.45, curve: Curves.easeOutCubic),
      ),
    );
    _controller.forward();
    _timer = Timer(_duration, _openHome);
  }

  void _openHome() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement<void, void>(
      PageRouteBuilder<void>(
        pageBuilder: (_, animation, secondaryAnimation) => const HomePage(),
        transitionDuration: const Duration(milliseconds: 350),
        transitionsBuilder: (_, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: const Color(0xFF12353C),
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF12353C), Color(0xFF096B62), Color(0xFF12353C)],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              const Positioned(top: -105, right: -100, child: _Ring(size: 320)),
              const Positioned(bottom: -145, left: -120, child: _Ring(size: 360)),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            FadeTransition(
                              opacity: _fade,
                              child: ScaleTransition(
                                scale: _scale,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 108,
                                      height: 108,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [Color(0xFF50D6B2), Color(0xFF19A887)],
                                        ),
                                        borderRadius: BorderRadius.circular(30),
                                        border: Border.all(color: const Color(0xFF83E5CD), width: 1.2),
                                        boxShadow: const [BoxShadow(color: Color(0x55001D21), blurRadius: 30, offset: Offset(0, 12))],
                                      ),
                                      child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 58),
                                    ),
                                    const SizedBox(height: 25),
                                    const Text(
                                      'MySaku',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: Colors.white, fontSize: 46, fontWeight: FontWeight.w800, letterSpacing: -2),
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Uang teratur, masa depan lebih baik.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: Color(0xFFD1F3EA), fontSize: 15, height: 1.5),
                                    ),
                                    const SizedBox(height: 14),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                      decoration: BoxDecoration(color: const Color(0x1FFFFFFF), borderRadius: BorderRadius.circular(20)),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.shield_outlined, color: Color(0xFFA8F1DB), size: 15),
                                          SizedBox(width: 6),
                                          Flexible(child: Text('Keuangan pribadi • Offline', style: TextStyle(color: Color(0xFFE1F7F0), fontSize: 12))),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 42),
                            SizedBox(
                              width: 124,
                              child: AnimatedBuilder(
                                animation: _controller,
                                builder: (context, child) => ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: LinearProgressIndicator(
                                    value: _controller.value,
                                    minHeight: 4,
                                    backgroundColor: const Color(0x33FFFFFF),
                                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF76E6C5)),
                                    semanticsLabel: 'Animasi pembuka MySaku',
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text('PENCATAT KEUANGAN MAHASISWA', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFB7DFD5), fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 1.5)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0x15FFFFFF), width: 38),
      ),
    ),
  );
}
