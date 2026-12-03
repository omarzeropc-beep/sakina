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
    final items = <(String, String, IconData, VoidCallback)>[
      ('الصباح والمساء', 'الورد اليومي', Icons.wb_twilight,
          () => openCategory(context, morningEveningId)),
      ('بعد الصلاة', 'أذكار الصلاة', Icons.mosque_outlined,
          () => openCategory(context, afterPrayerId)),
      ('حصن المسلم', 'مكتبة الأذكار', Icons.shield_outlined,
          () => push(const HisnPage())),
      ('التسبيح', 'عدّاد الذكر', Icons.radio_button_checked,
          () => push(const TasbihPage())),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('الأذكار')),
      body: GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        children: [
          for (final (title, subtitle, icon, onTap) in items)
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: BorderSide(color: scheme.outlineVariant),
              ),
              child: InkWell(
                onTap: onTap,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: scheme.primaryContainer,
                      child: Icon(icon,
                          size: 30, color: scheme.onPrimaryContainer),
                    ),
                    const SizedBox(height: 10),
                    Text(title,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(subtitle,
                        style: TextStyle(
                            fontSize: 12, color: scheme.onSurfaceVariant)),
                  ],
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
