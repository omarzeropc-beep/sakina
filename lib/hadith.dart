import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

class Hadith {
  const Hadith(this.number, this.text);
  final num number;
  final String text;

  String get source => 'صحيح البخاري، رقم $number';
}

List<Hadith>? _cache;

Future<List<Hadith>> loadHadiths() async => _cache ??= [
      for (final h in jsonDecode(
          await rootBundle.loadString('assets/hadith.json')) as List)
        Hadith(h['n'] as num, h['t'] as String),
    ];

Hadith hadithFor(List<Hadith> all, DateTime day) {
  final days = DateTime.utc(day.year, day.month, day.day)
          .millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  return all[days % all.length];
}

class HadithCard extends StatelessWidget {
  const HadithCard({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FutureBuilder(
      future: loadHadiths(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox(height: 80);
        final h = hadithFor(snapshot.data!, DateTime.now());
        const gold = Color(0xFFB8944F);
        final dark = Theme.of(context).brightness == Brightness.dark;
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CustomPaint(
            foregroundPainter: const _FramePainter(gold),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: dark
                      ? const [Color(0xFF1D2622), Color(0xFF121917)]
                      : const [Color(0xFFFFFBF0), Color(0xFFF5E9CC)],
                ),
              ),
              child: Column(children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.auto_awesome, color: gold, size: 18),
                    SizedBox(width: 10),
                    Text('حديث اليوم',
                        style: TextStyle(
                            color: gold,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                    SizedBox(width: 10),
                    Icon(Icons.auto_awesome, color: gold, size: 18),
                  ],
                ),
                const Divider(color: gold, indent: 50, endIndent: 50),
                Text(h.text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontFamily: 'AmiriQuran', fontSize: 19, height: 2)),
                const SizedBox(height: 10),
                Text(h.source,
                    style: TextStyle(color: scheme.primary, fontSize: 13)),
                const SizedBox(height: 8),
                // يفتح قائمة المشاركة، ومنها: واتساب ← حالتي
                OutlinedButton.icon(
                  icon: const Icon(Icons.share, size: 18),
                  label: const Text('مشاركة لحالة واتساب'),
                  onPressed: () => SharePlus.instance.share(ShareParams(
                      text: 'حديث اليوم\n\n${h.text}\n\n${h.source}\n'
                          'من تطبيق سكينة')),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}

/// برواز مزدوج بنجمة ثمانية في كل ركن.
class _FramePainter extends CustomPainter {
  const _FramePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = color
      ..strokeWidth = 1.6;
    final rect = Offset.zero & size;
    canvas.drawRRect(
        RRect.fromRectAndRadius(rect.deflate(1), const Radius.circular(24)),
        line);
    canvas.drawRRect(
        RRect.fromRectAndRadius(rect.deflate(8), const Radius.circular(18)),
        line..strokeWidth = 0.8);
    final fill = Paint()..color = color;
    for (final c in [
      const Offset(15, 15),
      Offset(size.width - 15, 15),
      Offset(15, size.height - 15),
      Offset(size.width - 15, size.height - 15),
    ]) {
      for (var k = 0; k < 2; k++) {
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(k * 0.785398);
        canvas.drawRect(
            Rect.fromCircle(center: Offset.zero, radius: 5.5), fill);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.color != color;
}
