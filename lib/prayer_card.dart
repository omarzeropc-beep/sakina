import 'package:flutter/material.dart';

import 'prayers.dart';

/// مستطيل الصلاة القادمة: خلفية مسجد مرسومة وشريط للوقت المتبقي.
class NextPrayerCard extends StatelessWidget {
  const NextPrayerCard({
    super.key,
    required this.city,
    required this.next,
    required this.remaining,
    required this.progress,
    required this.color,
    this.onCityTap,
  });

  final String city;
  final Prayer next;
  final Duration remaining;
  final double progress;
  final Color color;
  final VoidCallback? onCityTap;

  @override
  Widget build(BuildContext context) {
    String two(int n) => n.toString().padLeft(2, '0');
    final countdown = '${two(remaining.inHours)}:'
        '${two(remaining.inMinutes % 60)}:${two(remaining.inSeconds % 60)}';

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: CustomPaint(
        painter: _MosquePainter(color),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Colors.white),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // الضغط على المدينة يفتح قائمة الاختيار.
                GestureDetector(
                  onTap: onCityTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black38,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.location_on_outlined,
                          color: Colors.white70, size: 20),
                      const SizedBox(width: 6),
                      Text(city),
                      const Icon(Icons.arrow_drop_down, color: Colors.white),
                    ]),
                  ),
                ),
                const SizedBox(height: 20),
                const Text('الصلاة القادمة',
                    style: TextStyle(color: Colors.white70)),
                Text(next.name,
                    style: const TextStyle(
                        fontSize: 34, fontWeight: FontWeight.bold)),
                Text(formatTime(next.time),
                    style: const TextStyle(
                        fontSize: 52, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.black45,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(children: [
                    Row(children: [
                      const Icon(Icons.hourglass_bottom,
                          color: Colors.white70, size: 20),
                      const SizedBox(width: 6),
                      const Text('متبقي على الأذان'),
                      const Spacer(),
                      Text(countdown,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              fontFeatures: [FontFeature.tabularFigures()])),
                    ]),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(6),
                      color: const Color(0xFFE8C77A),
                      backgroundColor: Colors.white24,
                    ),
                  ]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MosquePainter extends CustomPainter {
  const _MosquePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color, Color.lerp(color, Colors.black, 0.7)!],
        ).createShader(rect),
    );

    // المسجد في الجهة اليسرى حتى يظل النص واضحاً.
    final w = size.width * 0.58;
    final base = size.height;
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.14);

    void dome(double cx, double bottom, double r) {
      canvas.drawPath(
        Path()
          ..moveTo(cx - r, bottom)
          ..cubicTo(cx - r * 1.25, bottom - r, cx - r * 0.2,
              bottom - r * 1.1, cx, bottom - r * 1.55)
          ..cubicTo(cx + r * 0.2, bottom - r * 1.1, cx + r * 1.25,
              bottom - r, cx + r, bottom)
          ..close(),
        paint,
      );
    }

    void minaret(double x) {
      final top = base * 0.25;
      canvas.drawRect(Rect.fromLTRB(x - 6, top, x + 6, base), paint);
      canvas.drawRect(Rect.fromLTRB(x - 10, top + 26, x + 10, top + 32), paint);
      dome(x, top, 8);
    }

    final wall = base * 0.68;
    canvas.drawRect(Rect.fromLTRB(w * 0.18, wall, w * 0.86, base), paint);
    dome(w * 0.52, wall, w * 0.2);
    dome(w * 0.28, wall, w * 0.09);
    dome(w * 0.76, wall, w * 0.09);
    minaret(w * 0.08);
    minaret(w * 0.96);
  }

  @override
  bool shouldRepaint(_MosquePainter old) => old.color != color;
}
