import 'dart:async';

import 'package:flutter/material.dart';

import 'settings.dart';
import 'share_app.dart';
import 'shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.settings});
  final AppSettings settings;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 3), () {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => Shell(settings: widget.settings)),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFE8C77A);
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF12604F), Color(0xFF0A3B36), Color(0xFF041A1C)],
          ),
        ),
        child: CustomPaint(
          painter: const _StarsPainter(),
          child: SafeArea(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 1400),
              curve: Curves.easeOutCubic,
              builder: (_, v, child) => Opacity(
                opacity: v,
                child: Transform.translate(
                    offset: Offset(0, 30 * (1 - v)), child: child),
              ),
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  Image.asset('assets/logo.png', width: 220),
                  const Text('سكينة',
                      style: TextStyle(
                          fontSize: 68,
                          height: 1.3,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                  const Text('صلاة  •  ورد  •  أذكار',
                      style: TextStyle(fontSize: 18, color: Colors.white70)),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 32, vertical: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: gold),
                      borderRadius: BorderRadius.circular(40),
                    ),
                    child: const Text('صدقة جارية',
                        style: TextStyle(fontSize: 22, color: gold)),
                  ),
                  const Spacer(flex: 3),
                  const Text('تطوير التطبيق',
                      style: TextStyle(color: Colors.white60)),
                  const Text('Omar Hussein',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                          fontSize: 20,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.bold,
                          color: gold)),
                  const SizedBox(height: 10),
                  const Text('الإصدار $appVersion',
                      style: TextStyle(color: Colors.white54, fontSize: 13)),
                  const SizedBox(height: 22),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StarsPainter extends CustomPainter {
  const _StarsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x22E8C77A);
    // نجوم ثمانية متناثرة بنمط ثابت.
    for (var i = 0; i < 28; i++) {
      final c = Offset((i * 137.5) % size.width, (i * 89.3) % size.height);
      final r = 3.0 + i % 4 * 2;
      for (var k = 0; k < 2; k++) {
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(k * 0.785398);
        canvas.drawRect(
            Rect.fromCircle(center: Offset.zero, radius: r), paint);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_StarsPainter old) => false;
}
