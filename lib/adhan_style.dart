// اختيار شكل ولون شاشة الأذان مع معاينة حقيقية.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notifications.dart';

const _styles = ['كلاسيكي', 'المحراب', 'الليل', 'الزخرفة'];
const _colors = [
  Color(0xFF12604F),
  Color(0xFF1D4E89),
  Color(0xFF4B2E83),
  Color(0xFF8A5A2B),
  Color(0xFF8E2746),
  Color(0xFF2B2B2B),
];

class AdhanStylePage extends StatefulWidget {
  const AdhanStylePage({super.key});

  @override
  State<AdhanStylePage> createState() => _AdhanStylePageState();
}

class _AdhanStylePageState extends State<AdhanStylePage> {
  int _style = 0;
  int _color = 0;
  Future<Uint8List?>? _preview;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      _show(p.getInt('adhan_style') ?? 0, p.getInt('adhan_color') ?? 0);
    });
  }

  void _show(int style, int color) => setState(() {
        _style = style;
        _color = color;
        _preview = native.invokeMethod<Uint8List>(
            'previewAdhan', {'style': style, 'color': color});
      });

  Future<void> _set(int style, int color) async {
    _show(style, color);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('adhan_style', style);
    await prefs.setInt('adhan_color', color);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('شكل شاشة الأذان')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          SizedBox(
            height: 420,
            child: FutureBuilder(
              future: _preview,
              builder: (context, snapshot) => snapshot.data == null
                  ? const Center(child: Icon(Icons.mosque, size: 60))
                  : Image.memory(snapshot.data!, gaplessPlayback: true),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
            for (var i = 0; i < _styles.length; i++)
              ChoiceChip(
                label: Text(_styles[i]),
                selected: i == _style,
                onSelected: (_) => _set(i, _color),
              ),
          ]),
          const SizedBox(height: 14),
          Wrap(alignment: WrapAlignment.center, spacing: 12, children: [
            for (var i = 0; i < _colors.length; i++)
              InkWell(
                customBorder: const CircleBorder(),
                onTap: () => _set(_style, i),
                child: CircleAvatar(
                  backgroundColor: _colors[i],
                  child: i == _color
                      ? const Icon(Icons.check, color: Colors.white)
                      : null,
                ),
              ),
          ]),
        ]),
      );
}
