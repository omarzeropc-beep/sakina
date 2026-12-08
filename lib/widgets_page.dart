import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notifications.dart';

const _widgets = <(String, String, String)>[
  ('PrayerWidget', 'الكلاسيكي', '4×3 • ساعة والصلوات الخمس'),
  ('GridPrayerWidget', 'الشبكة', '4×3 • ست خانات للمواقيت'),
  ('SidePrayerWidget', 'الساعة والمواقيت', '4×2 • ساعة بجانب القائمة'),
  ('NextPrayerWidget', 'المربع', '2×2 • الصلاة القادمة'),
  ('PrayerListWidget', 'القائمة', '2×4 • كل المواقيت بالطول'),
  ('PrayerStripWidget', 'الشريط', '4×1 • سطر واحد'),
  ('AnalogPrayerWidget', 'الساعة الدائرية', '2×2 • ساعة بعقارب'),
  ('ArchPrayerWidget', 'المحراب', '3×3 • شريط الوقت المتبقي'),
  ('RadioWidget', 'مشغّل الإذاعة', '4×2 • تشغيل وإيقاف وتقليب'),
  ('DateWidget', 'التاريخ', 'هجري وميلادي'),
  ('HadithWidget', 'حديث اليوم', 'من صحيح البخاري'),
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
      if (mounted) {
        setState(() {
          _color = i < 0 ? null : i;
          _hindi = p.getBool('widget_hindi') ?? false;
        });
      }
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
    _previews.clear();
    await native.invokeMethod('updateWidgets');
    if (mounted) setState(() {});
  }

  Future<void> _add(String name) async {
    final ok = await native.invokeMethod<bool>('pinWidget', {'name': name});
    if (ok != true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('اضغط مطولاً على الشاشة الرئيسية ثم اختر الودجيت')));
    }
  }

  bool _hindi = false;
  final _previews = <String, Future<Uint8List?>>{};

  Future<void> _setDigits(bool hindi) async {
    setState(() {
      _hindi = hindi;
      _previews.clear();
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('widget_hindi', hindi);
    await native.invokeMethod('updateWidgets');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الودجيت')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('شكل الأرقام في الودجيت', textAlign: TextAlign.center),
          const SizedBox(height: 6),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('123')),
              ButtonSegment(value: true, label: Text('١٢٣')),
            ],
            selected: {_hindi},
            onSelectionChanged: (v) => _setDigits(v.first),
          ),
          const SizedBox(height: 10),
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
          for (final (id, title, subtitle) in _widgets)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(children: [
                  // صورة الودجيت كما ستظهر على الشاشة.
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 230),
                    child: FutureBuilder(
                      future: _previews[id] ??= native
                          .invokeMethod<Uint8List>(
                              'previewWidget', {'name': id}),
                      builder: (context, snapshot) => snapshot.data == null
                          ? const SizedBox(
                              height: 90, child: Icon(Icons.widgets, size: 40))
                          : Image.memory(snapshot.data!),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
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
                ]),
              ),
            ),
        ],
      ),
    );
  }
}
