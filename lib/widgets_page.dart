import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notifications.dart';

enum _Shape { rounded, squircle, leaf, pill, circle, arch }

const _widgets = <(String, String, String, IconData, _Shape)>[
  ('PrayerWidget', 'الكلاسيكي', '4×3 • ساعة والصلوات الخمس',
      Icons.view_week, _Shape.rounded),
  ('NextPrayerWidget', 'المربع', '2×2 • الصلاة القادمة',
      Icons.access_time_filled, _Shape.squircle),
  ('PrayerListWidget', 'القائمة', '2×4 • كل المواقيت بالطول',
      Icons.format_list_bulleted, _Shape.leaf),
  ('PrayerStripWidget', 'الشريط', '4×1 • سطر واحد',
      Icons.horizontal_rule, _Shape.pill),
  ('AnalogPrayerWidget', 'الساعة الدائرية', '2×2 • ساعة بعقارب',
      Icons.watch_later_outlined, _Shape.circle),
  ('ArchPrayerWidget', 'المحراب', '3×3 • شريط الوقت المتبقي',
      Icons.mosque, _Shape.arch),
  ('RadioWidget', 'مشغّل الإذاعة', '4×2 • تشغيل وإيقاف وتقليب',
      Icons.radio, _Shape.rounded),
  ('DateWidget', 'التاريخ', 'هجري وميلادي', Icons.calendar_today,
      _Shape.rounded),
  ('HadithWidget', 'حديث اليوم', 'من صحيح البخاري', Icons.format_quote,
      _Shape.rounded),
];

const _colors = <(Color, Color)>[
  (Color(0xFF146B5B), Color(0xFF061F1B)),
  (Color(0xFF1D4E89), Color(0xFF08182E)),
  (Color(0xFF2B2B2B), Color(0xFF050505)),
  (Color(0xFF5B3A8E), Color(0xFF1C0F30)),
  (Color(0xFF8A5A2B), Color(0xFF2C1A09)),
  (Color(0xFF9B2C4B), Color(0xFF33091A)),
  (Color(0xFF00838F), Color(0xFF00282D)),
  (Color(0xFF2E7D32), Color(0xFF0B2A0E)),
  (Color(0xFF283593), Color(0xFF0A0F36)),
  (Color(0xFFB23A1E), Color(0xFF3B0E05)),
  (Color(0xFF546E7A), Color(0xFF162026)),
  (Color(0xFF827717), Color(0xFF2A2605)),
  (Color(0xFFAD1457), Color(0xFF39041B)),
  (Color(0xFF0277BD), Color(0xFF012840)),
  (Color(0xFF6D4C41), Color(0xFF211510)),
  // شفاف
  (Color(0x99000000), Color(0x99000000)),
];

class WidgetsPage extends StatefulWidget {
  const WidgetsPage({super.key});

  @override
  State<WidgetsPage> createState() => _WidgetsPageState();
}

class _WidgetsPageState extends State<WidgetsPage> {
  // null: اللون يتغير مع الصلاة
  int? _color;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final top = p.getInt('widget_top');
      final i = _colors.indexWhere((c) => c.$1.toARGB32() == top);
      if (mounted) setState(() => _color = i < 0 ? null : i);
    });
  }

  Future<void> _setColor(int? i) async {
    setState(() => _color = i);
    final prefs = await SharedPreferences.getInstance();
    if (i == null) {
      await prefs.remove('widget_top');
      await prefs.remove('widget_bottom');
    } else {
      await prefs.setInt('widget_top', _colors[i].$1.toARGB32());
      await prefs.setInt('widget_bottom', _colors[i].$2.toARGB32());
    }
    await native.invokeMethod('updateWidgets');
  }

  Future<void> _add(String name) async {
    final ok = await native.invokeMethod<bool>('pinWidget', {'name': name});
    if (ok != true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('اضغط مطولاً على الشاشة الرئيسية ثم اختر الودجيت')));
    }
  }

  Widget _preview(_Shape shape, IconData icon, (Color, Color) colors) {
    final size = switch (shape) {
      _Shape.pill => const Size(92, 36),
      _Shape.leaf => const Size(56, 84),
      _Shape.arch => const Size(72, 84),
      _ => const Size(72, 72),
    };
    final radius = switch (shape) {
      _Shape.circle || _Shape.pill => BorderRadius.circular(50),
      _Shape.squircle => BorderRadius.circular(26),
      _Shape.leaf => const BorderRadius.only(
          topLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
          topRight: Radius.circular(5),
          bottomLeft: Radius.circular(5)),
      _Shape.arch => const BorderRadius.only(
          topLeft: Radius.circular(36),
          topRight: Radius.circular(36),
          bottomLeft: Radius.circular(10),
          bottomRight: Radius.circular(10)),
      _Shape.rounded => BorderRadius.circular(16),
    };
    return SizedBox(
      width: 92,
      child: Center(
        child: Container(
          width: size.width,
          height: size.height,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: const Color(0xFFE8C77A)),
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [colors.$1, colors.$2]),
          ),
          child: Icon(icon, color: const Color(0xFFE8C77A), size: 26),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = _color == null ? _colors.first : _colors[_color!];
    return Scaffold(
      appBar: AppBar(title: const Text('الودجيت')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: SwitchListTile(
              title: const Text('اللون يتغير حسب وقت الصلاة'),
              subtitle: const Text('فجر، ظهر، عصر، مغرب، عشاء'),
              value: _color == null,
              onChanged: (v) => _setColor(v ? null : 0),
            ),
          ),
          const SizedBox(height: 10),
          const Text('أو اختر لوناً ثابتاً', textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < _colors.length; i++)
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => _setColor(i),
                  child: CircleAvatar(
                    radius: 19,
                    backgroundColor: _colors[i].$1,
                    child: i == _color
                        ? const Icon(Icons.check, color: Colors.white)
                        : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          for (final (id, title, subtitle, icon, shape) in _widgets)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  _preview(shape, icon, shown),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.bold)),
                        Text(subtitle),
                      ],
                    ),
                  ),
                  FilledButton(
                      onPressed: () => _add(id), child: const Text('إضافة')),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}
