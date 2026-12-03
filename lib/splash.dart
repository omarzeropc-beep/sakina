import 'dart:async';

import 'package:flutter/material.dart';

import 'settings.dart';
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
    final base = widget.settings.color;
    const gold = Color(0xFFE8C77A);
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [base, Color.lerp(base, Colors.black, 0.65)!],
          ),
        ),
        child: SafeArea(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1400),
            builder: (_, value, child) => Opacity(opacity: value, child: child),
            child: const Column(
              children: [
                Spacer(flex: 3),
                Icon(Icons.mosque_rounded, size: 88, color: gold),
                SizedBox(height: 16),
                Text('سكينة',
                    style: TextStyle(
                        fontSize: 64,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                Text('صلاة - ورد - أذكار',
                    style: TextStyle(fontSize: 18, color: Colors.white70)),
                SizedBox(height: 24),
                Text('صدقة جارية',
                    style: TextStyle(fontSize: 24, color: gold)),
                Spacer(flex: 4),
                Text('تطوير التطبيق',
                    style: TextStyle(color: Colors.white70)),
                Text('Omar Hussein',
                    style: TextStyle(fontSize: 18, color: Colors.white)),
                SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
