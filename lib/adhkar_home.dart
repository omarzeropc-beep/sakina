import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'adhkar.dart';

class AdhkarHome extends StatelessWidget {
  const AdhkarHome({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    void push(Widget page) => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    final items = <(String, String, IconData, List<Color>, VoidCallback)>[
      ('الصباح والمساء', 'ورد اليوم والليلة', Icons.wb_twilight,
          const [Color(0xFFB26A00), Color(0xFF5D3200)],
          () => openCategory(context, morningEveningId)),
      ('بعد الصلاة', 'أذكار دبر الصلوات', Icons.mosque_outlined,
          [scheme.primary, Color.lerp(scheme.primary, Colors.black, 0.5)!],
          () => openCategory(context, afterPrayerId)),
      ('حصن المسلم', 'كل الأذكار والأدعية', Icons.shield_outlined,
          const [Color(0xFF1D4E89), Color(0xFF0B2342)],
          () => push(const HisnPage())),
      ('التسبيح', 'عدّاد الذكر', Icons.radio_button_checked,
          const [Color(0xFF6B3FA0), Color(0xFF32194F)],
          () => push(const TasbihPage())),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('الأذكار')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final (title, subtitle, icon, colors, onTap) in items)
            Container(
              height: 112,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: LinearGradient(colors: colors),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(26),
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.white24,
                        child: Icon(icon,
                            size: 32, color: const Color(0xFFE8C77A)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold)),
                            Text(subtitle,
                                style:
                                    const TextStyle(color: Colors.white70)),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_left, color: Colors.white70),
                    ]),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class TasbihPage extends StatefulWidget {
  const TasbihPage({super.key});

  @override
  State<TasbihPage> createState() => _TasbihPageState();
}

class _TasbihPageState extends State<TasbihPage> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التسبيح'), actions: [
        IconButton(
          tooltip: 'تصفير',
          icon: const Icon(Icons.refresh),
          onPressed: () => setState(() => _count = 0),
        ),
      ]),
      body: Center(
        child: SizedBox.square(
          dimension: 240,
          child: FilledButton(
            style: FilledButton.styleFrom(shape: const CircleBorder()),
            onPressed: () {
              HapticFeedback.lightImpact();
              setState(() => _count++);
            },
            child: Text('$_count', style: const TextStyle(fontSize: 64)),
          ),
        ),
      ),
    );
  }
}
