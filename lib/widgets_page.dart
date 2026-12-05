import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

// نفس ألوان خلفيات الودجيت في أندرويد.
const _colors = <(Color, Color)>[
  (Color(0xFF146B5B), Color(0xFF061F1B)),
  (Color(0xFF1D4E89), Color(0xFF08182E)),
  (Color(0xFF2B2B2B), Color(0xFF050505)),
  (Color(0xFF5B3A8E), Color(0xFF1C0F30)),
  (Color(0xFF8A5A2B), Color(0xFF2C1A09)),
];

class WidgetsPage extends StatefulWidget {
  const WidgetsPage({super.key});

  @override
  State<WidgetsPage> createState() => _WidgetsPageState();
}

class _WidgetsPageState extends State<WidgetsPage> {
  int _color = 0;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _color = p.getInt('widget_color') ?? 0);
    });
  }

  Future<void> _setColor(int i) async {
    setState(() => _color = i);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('widget_color', i);
    await native.invokeMethod('updateWidgets');
  }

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
          const Text('لون الودجيت', textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < _colors.length; i++)
              Padding(
                padding: const EdgeInsets.all(6),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => _setColor(i),
                  child: CircleAvatar(
                    backgroundColor: _colors[i].$1,
                    child: i == _color
                        ? const Icon(Icons.check, color: Colors.white)
                        : null,
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          for (final (id, title, subtitle, icon) in _widgets)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [_colors[_color].$1, _colors[_color].$2]),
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
