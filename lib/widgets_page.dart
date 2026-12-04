import 'package:flutter/material.dart';

import 'notifications.dart';

const _widgets = <(String, String, String, IconData)>[
  ('PrayerWidget', 'مواقيت الصلاة', 'الساعة، والعد التنازلي، والصلوات الخمس',
      Icons.view_week),
  ('NextPrayerWidget', 'الصلاة القادمة', 'حجم صغير مع العد التنازلي',
      Icons.timer_outlined),
  ('DateWidget', 'التاريخ', 'هجري وميلادي', Icons.calendar_today),
  ('HadithWidget', 'حديث اليوم', 'من صحيح البخاري', Icons.format_quote),
  ('RadioWidget', 'إذاعة القرآن', 'يفتح التطبيق', Icons.radio),
];

class WidgetsPage extends StatelessWidget {
  const WidgetsPage({super.key});

  Future<void> _add(BuildContext context, String name) async {
    final ok = await native.invokeMethod<bool>('pinWidget', {'name': name});
    if (ok != true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('اضغط مطولاً على الشاشة الرئيسية ثم اختر الودجيت')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الودجيت')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final (id, title, subtitle, icon) in _widgets)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF146B5B), Color(0xFF061F1B)]),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(children: [
                Icon(icon, color: const Color(0xFFE8C77A), size: 36),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold)),
                      Text(subtitle,
                          style: const TextStyle(color: Colors.white70)),
                    ],
                  ),
                ),
                FilledButton(
                    onPressed: () => _add(context, id),
                    child: const Text('إضافة')),
              ]),
            ),
        ],
      ),
    );
  }
}
