import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';

import 'adhan_style.dart';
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
        Card(
          child: ListTile(
            leading: const Icon(Icons.wallpaper_outlined),
            title: const Text('شكل شاشة الأذان'),
            subtitle: const Text('أشكال وألوان'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const AdhanStylePage())),
          ),
        ),
        const ListTile(
          leading: Icon(Icons.volume_off_outlined),
          title: Text('لإسكات الأذان اضغط زر رفع أو خفض الصوت'),
          subtitle: Text('الأذان يتبع مستوى صوت الوسائط، فتأكد أنه غير صفر'),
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
  late int _mode = widget.settings.salawatMode;
  late bool _silent = widget.settings.salawatInSilent;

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
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 0, label: Text('صوت وإشعار')),
            ButtonSegment(value: 1, label: Text('صوت فقط')),
            ButtonSegment(value: 2, label: Text('إشعار فقط')),
          ],
          selected: {_mode},
          onSelectionChanged: (s) => setState(() => _mode = s.first),
        ),
        const SizedBox(height: 8),
        if (_mode != 2) ...[
          SwitchListTile(
            title: const Text('التشغيل حتى في الوضع الصامت'),
            subtitle: const Text('يعمل حينها بمستوى صوت المنبه'),
            value: _silent,
            onChanged: (v) => setState(() => _silent = v),
          ),
          const Card(
            child: ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('الصوت يتبع مستوى صوت الإشعارات'),
              subtitle: Text(
                  'في الصامت أو الاهتزاز لن تسمعه إلا إذا فعلت الخيار السابق'),
            ),
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.volume_up),
            label: const Text('تجربة الصوت'),
            onPressed: () =>
                testSalawat(_mode == 1, widget.settings.vibration, _silent),
          ),
        ],
        _save(
          context,
          () async {
            await widget.settings.setFlag('salawatSilent', _silent);
            await widget.settings.saveSalawat(
            enabled: _enabled,
            count: _count,
            sleep: _sleep,
            from: _from,
            to: _to,
            mode: _mode,
            );
          },
        ),
      ]),
    );
  }
}

class AdhkarReminderPage extends StatefulWidget {
  const AdhkarReminderPage({super.key, required this.settings});
  final AppSettings settings;

  @override
  State<AdhkarReminderPage> createState() => _AdhkarReminderPageState();
}

class _AdhkarReminderPageState extends State<AdhkarReminderPage> {
  late bool _morning = widget.settings.morningAdhkar;
  late bool _evening = widget.settings.eveningAdhkar;
  late int _morningAt = widget.settings.morningTime;
  late int _eveningAt = widget.settings.eveningTime;

  Widget _card(String title, IconData icon, bool enabled, int value,
      ValueChanged<bool> onToggle, ValueChanged<int> onTime) {
    final time = TimeOfDay(hour: value ~/ 60, minute: value % 60);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(children: [
        SwitchListTile(
          secondary: Icon(icon),
          title: Text(title),
          value: enabled,
          onChanged: onToggle,
        ),
        if (enabled)
          ListTile(
            title: const Text('وقت التذكير'),
            trailing: OutlinedButton(
              onPressed: () async {
                final picked =
                    await showTimePicker(context: context, initialTime: time);
                if (picked != null && mounted) {
                  onTime(picked.hour * 60 + picked.minute);
                }
              },
              child: Text(time.format(context)),
            ),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تذكير الأذكار')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        _card('أذكار الصباح', Icons.wb_sunny_outlined, _morning, _morningAt,
            (v) => setState(() => _morning = v),
            (v) => setState(() => _morningAt = v)),
        _card('أذكار المساء', Icons.nights_stay_outlined, _evening, _eveningAt,
            (v) => setState(() => _evening = v),
            (v) => setState(() => _eveningAt = v)),
        _save(
          context,
          () => widget.settings.saveAdhkarReminders(
            morning: _morning,
            evening: _evening,
            morningAt: _morningAt,
            eveningAt: _eveningAt,
          ),
        ),
      ]),
    );
  }
}

const methodNames = <CalculationMethod, String>{
  CalculationMethod.egyptian: 'الهيئة المصرية العامة للمساحة',
  CalculationMethod.umm_al_qura: 'أم القرى - مكة المكرمة',
  CalculationMethod.muslim_world_league: 'رابطة العالم الإسلامي',
  CalculationMethod.dubai: 'دبي',
  CalculationMethod.kuwait: 'الكويت',
  CalculationMethod.qatar: 'قطر',
  CalculationMethod.karachi: 'جامعة العلوم الإسلامية - كراتشي',
  CalculationMethod.north_america: 'أمريكا الشمالية (ISNA)',
  CalculationMethod.moon_sighting_committee: 'لجنة رؤية الهلال',
  CalculationMethod.singapore: 'سنغافورة وجنوب شرق آسيا',
};

class CalculationPage extends StatelessWidget {
  const CalculationPage({super.key, required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget option(String title, bool selected, VoidCallback onTap) => Card(
          margin: const EdgeInsets.only(bottom: 6),
          color: selected ? scheme.primary.withValues(alpha: 0.16) : null,
          child: ListTile(
            title: Text(title),
            trailing:
                selected ? Icon(Icons.check_circle, color: scheme.primary) : null,
            onTap: onTap,
          ),
        );
    Widget heading(String text) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(text,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        );

    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('طريقة الحساب')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          heading('حساب وقت العصر'),
          option('الجمهور (الشافعي والمالكي والحنبلي)', !settings.hanafiAsr,
              () => settings.setFlag('hanafi', false)),
          option('الحنفي', settings.hanafiAsr,
              () => settings.setFlag('hanafi', true)),
          heading('طريقة حساب المواقيت'),
          option('تلقائي حسب المدينة', settings.method == null,
              () => settings.setMethod(null)),
          for (final entry in methodNames.entries)
            option(entry.value, settings.method == entry.key,
                () => settings.setMethod(entry.key)),
        ]),
      ),
    );
  }
}
