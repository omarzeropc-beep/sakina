import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'adhkar.dart';
import 'audio.dart';
import 'calendar.dart';
import 'mushaf.dart';

class SectionsPage extends StatelessWidget {
  const SectionsPage({super.key});

  static const _groups = <String, List<(String, String, IconData)>>{
    'الأذكار': [
      ('التسبيح', 'عدّاد الذكر', Icons.radio_button_checked),
      ('الصباح والمساء', 'الورد اليومي', Icons.wb_twilight),
      ('بعد الصلاة', 'أذكار الصلاة', Icons.mosque_outlined),
      ('حصن المسلم', 'مكتبة الأذكار', Icons.shield_outlined),
    ],
    'القرآن الكريم': [
      ('المصحف', 'قراءة وورد', Icons.menu_book_outlined),
      ('الإذاعة', 'بث مباشر', Icons.radio_outlined),
      ('التلاوات', 'القراء', Icons.headphones_outlined),
    ],
    'المزيد': [
      ('التاريخ', 'هجري وميلادي', Icons.calendar_month_outlined),
      ('القبلة', 'تحديد الاتجاه', Icons.explore_outlined),
      ('كتب إسلامية', 'المكتبة', Icons.local_library_outlined),
    ],
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final group in _groups.entries) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(group.key,
                style: Theme.of(context).textTheme.titleMedium),
          ),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.25,
            children: [
              for (final (title, subtitle, icon) in group.value)
                Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                    side: BorderSide(color: scheme.outlineVariant),
                  ),
                  child: InkWell(
                    onTap: () {
                      final page = switch (title) {
                        'التسبيح' => const TasbihPage(),
                        'حصن المسلم' => const HisnPage(),
                        'المصحف' => const MushafPage(),
                        'الإذاعة' => const RadioPage(),
                        'التلاوات' => const RecitersPage(),
                        'التاريخ' => const CalendarPage(),
                        _ => null,
                      };
                      if (page != null) {
                        Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => page));
                      } else if (title == 'بعد الصلاة') {
                        openCategory(context, afterPrayerId);
                      } else if (group.key == 'الأذكار') {
                        openCategory(context, morningEveningId);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('$title: قريباً')));
                      }
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: scheme.primaryContainer,
                          child: Icon(icon,
                              size: 28, color: scheme.onPrimaryContainer),
                        ),
                        const SizedBox(height: 8),
                        Text(title,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        Text(subtitle,
                            style: TextStyle(
                                fontSize: 12, color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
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
