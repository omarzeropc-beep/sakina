import 'package:flutter/material.dart';

import 'notifications.dart';
import 'settings.dart';

Widget _save(BuildContext context, Future<void> Function() action) => Padding(
      padding: const EdgeInsets.only(top: 18),
      child: FilledButton.icon(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        icon: const Icon(Icons.save_outlined),
        label: const Text('حفظ'),
        onPressed: () async {
          await action();
          if (context.mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('تم الحفظ')));
          }
        },
      ),
    );

class AppearancePage extends StatefulWidget {
  const AppearancePage({super.key, required this.settings});
  final AppSettings settings;

  @override
  State<AppearancePage> createState() => _AppearancePageState();
}

class _AppearancePageState extends State<AppearancePage> {
  late ThemeMode _mode = widget.settings.themeMode;
  late int _color = widget.settings.colorIndex;

  @override
  Widget build(BuildContext context) {
    final color = themeColors[_color];
    final dark = _mode == ThemeMode.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('المظهر والألوان')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        // معاينة قبل الحفظ
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF0E1514) : const Color(0xFFF8F5EE),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: color),
          ),
          child: Column(children: [
            Container(
              height: 90,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                    colors: [color, Color.lerp(color, Colors.black, 0.55)!]),
              ),
              child: const Text('الصلاة القادمة',
                  style: TextStyle(color: Colors.white, fontSize: 22)),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF18211F) : Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(children: [
                Icon(Icons.wb_sunny, color: color),
                const SizedBox(width: 10),
                Text('معاينة',
                    style:
                        TextStyle(color: dark ? Colors.white : Colors.black)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        SegmentedButton<ThemeMode>(
          segments: const [
            ButtonSegment(
                value: ThemeMode.light,
                icon: Icon(Icons.light_mode),
                label: Text('فاتح')),
            ButtonSegment(
                value: ThemeMode.dark,
                icon: Icon(Icons.dark_mode),
                label: Text('داكن')),
          ],
          selected: {_mode},
          onSelectionChanged: (s) => setState(() => _mode = s.first),
        ),
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: 6,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (var i = 0; i < themeColors.length; i++)
              InkWell(
                customBorder: const CircleBorder(),
                onTap: () => setState(() => _color = i),
                child: CircleAvatar(
                  backgroundColor: themeColors[i],
                  child: i == _color
                      ? const Icon(Icons.check, color: Colors.white)
                      : null,
                ),
              ),
          ],
        ),
        _save(context, () => widget.settings.saveTheme(_mode, _color)),
      ]),
    );
  }
}

class AdhanOptionsPage extends StatefulWidget {
  const AdhanOptionsPage({super.key, required this.settings});
  final AppSettings settings;

  @override
  State<AdhanOptionsPage> createState() => _AdhanOptionsPageState();
}

class _AdhanOptionsPageState extends State<AdhanOptionsPage> {
  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return Scaffold(
      appBar: AppBar(title: const Text('الأذان وشاشة الصلاة')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SwitchListTile(
          title: const Text('تشغيل الأذان'),
          value: s.adhanAlerts,
          onChanged: (v) async {
            await s.setFlag('adhan', v);
            if (mounted) setState(() {});
          },
        ),
        SwitchListTile(
          title: const Text('إظهار شاشة عند وقت الصلاة'),
          subtitle: const Text(
              'تظهر كاملة والشاشة مقفولة، وأثناء الاستخدام تظهر كإشعار'),
          value: s.adhanScreen,
          onChanged: (v) async {
            await s.setFlag('adhanScreen', v);
            if (v &&
                await native.invokeMethod<bool>('fullScreenAllowed') == false) {
              await native.invokeMethod('fullScreenSettings');
            }
            if (mounted) setState(() {});
          },
        ),
        const ListTile(
          leading: Icon(Icons.volume_off_outlined),
          title: Text('لإسكات الأذان اضغط زر رفع أو خفض الصوت'),
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.play_arrow),
          label: const Text('تجربة الأذان'),
          onPressed: () => testAdhan(s),
        ),
        TextButton.icon(
          icon: const Icon(Icons.stop),
          label: const Text('إيقاف'),
          onPressed: stopTest,
        ),
      ]),
    );
  }
}

class IqamaPage extends StatefulWidget {
  const IqamaPage({super.key, required this.settings});
  final AppSettings settings;

  @override
  State<IqamaPage> createState() => _IqamaPageState();
}

class _IqamaPageState extends State<IqamaPage> {
  static const _names = ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
  late final _enabled =
      List.generate(5, (i) => widget.settings.iqamaEnabled(i));
  late final _minutes =
      List.generate(5, (i) => widget.settings.iqamaMinutes(i));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإقامة')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        for (var i = 0; i < 5; i++)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(children: [
                Expanded(
                  child: Text(_names[i],
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                DropdownButton<int>(
                  value: _minutes[i],
                  items: [
                    for (final m in {5, 10, 15, 20, 25, 30, _minutes[i]})
                      DropdownMenuItem(value: m, child: Text('بعد $m د')),
                  ],
                  onChanged: _enabled[i]
                      ? (v) => setState(() => _minutes[i] = v!)
                      : null,
                ),
                const SizedBox(width: 8),
                Switch(
                  value: _enabled[i],
                  onChanged: (v) => setState(() => _enabled[i] = v),
                ),
              ]),
            ),
          ),
        _save(context, () => widget.settings.saveIqama(_enabled, _minutes)),
      ]),
    );
  }
}

class SalawatPage extends StatefulWidget {
  const SalawatPage({super.key, required this.settings});
  final AppSettings settings;

  @override
  State<SalawatPage> createState() => _SalawatPageState();
}

class _SalawatPageState extends State<SalawatPage> {
  late bool _enabled = widget.settings.salawatAlerts;
  late int _count = widget.settings.salawatCount;
  late bool _sleep = widget.settings.sleepEnabled;
  late int _from = widget.settings.sleepFrom;
  late int _to = widget.settings.sleepTo;
  late bool _soundOnly = widget.settings.salawatSoundOnly;

  Widget _time(String label, int value, ValueChanged<int> onChanged) {
    final time = TimeOfDay(hour: value ~/ 60, minute: value % 60);
    return ListTile(
      title: Text(label),
      trailing: OutlinedButton(
        onPressed: () async {
          final picked =
              await showTimePicker(context: context, initialTime: time);
          if (picked != null && mounted) {
            setState(() => onChanged(picked.hour * 60 + picked.minute));
          }
        },
        child: Text(time.format(context)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الصلاة على النبي')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SwitchListTile(
          title: const Text('تفعيل التذكير'),
          value: _enabled,
          onChanged: (v) => setState(() => _enabled = v),
        ),
        ListTile(
          title: const Text('عدد المرات في اليوم'),
          trailing: DropdownButton<int>(
            value: _count,
            items: [
              for (final n in [1, 2, 3, 4, 5, 8, 10, 15, 20, 24])
                DropdownMenuItem(value: n, child: Text('$n')),
            ],
            onChanged: (v) => setState(() => _count = v!),
          ),
        ),
        SwitchListTile(
          title: const Text('وقت النوم'),
          subtitle: const Text('لا تذكير خلاله'),
          value: _sleep,
          onChanged: (v) => setState(() => _sleep = v),
        ),
        if (_sleep) ...[
          _time('أنام الساعة', _from, (v) => _from = v),
          _time('أستيقظ الساعة', _to, (v) => _to = v),
        ],
        const SizedBox(height: 8),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('صوت وإشعار')),
            ButtonSegment(value: true, label: Text('صوت فقط')),
          ],
          selected: {_soundOnly},
          onSelectionChanged: (s) => setState(() => _soundOnly = s.first),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.volume_up),
          label: const Text('تجربة الصوت'),
          onPressed: () => testSalawat(_soundOnly),
        ),
        _save(
          context,
          () => widget.settings.saveSalawat(
            enabled: _enabled,
            count: _count,
            sleep: _sleep,
            from: _from,
            to: _to,
            soundOnly: _soundOnly,
          ),
        ),
      ]),
    );
  }
}
