import 'package:flutter/material.dart';

import 'notifications.dart';
import 'settings.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الضبط')),
      body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('المدينة'),
        DropdownButton<String>(
          isExpanded: true,
          value: settings.city.name,
          items: [
            for (final c in cities)
              DropdownMenuItem(value: c.name, child: Text(c.name)),
          ],
          onChanged: (name) => settings.setCity(name!),
        ),
        const SizedBox(height: 24),
        const Text('المظهر'),
        const SizedBox(height: 8),
        SegmentedButton<ThemeMode>(
          segments: const [
            ButtonSegment(value: ThemeMode.system, label: Text('تلقائي')),
            ButtonSegment(value: ThemeMode.light, label: Text('فاتح')),
            ButtonSegment(value: ThemeMode.dark, label: Text('داكن')),
          ],
          selected: {settings.themeMode},
          onSelectionChanged: (s) => settings.setThemeMode(s.first),
        ),
        const SizedBox(height: 24),
        const Text('اللون'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          children: [
            for (var i = 0; i < themeColors.length; i++)
              InkWell(
                onTap: () => settings.setColor(i),
                customBorder: const CircleBorder(),
                child: CircleAvatar(
                  backgroundColor: themeColors[i],
                  child: settings.color == themeColors[i]
                      ? const Icon(Icons.check, color: Colors.white)
                      : null,
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),
        SwitchListTile(
          title: const Text('تنبيه الأذان'),
          value: settings.adhanAlerts,
          onChanged: (v) => settings.setFlag('adhan', v),
        ),
        SwitchListTile(
          title: const Text('تنبيه الإقامة'),
          value: settings.iqamaAlerts,
          onChanged: (v) => settings.setFlag('iqama', v),
        ),
        ListTile(
          title: const Text('الإقامة بعد الأذان'),
          trailing: DropdownButton<int>(
            value: settings.iqamaMinutes,
            items: [
              for (final m in [5, 10, 15, 20, 25])
                DropdownMenuItem(value: m, child: Text('$m دقيقة')),
            ],
            onChanged: (v) => settings.setIqamaMinutes(v!),
          ),
        ),
        SwitchListTile(
          title: const Text('تذكير الصلاة على النبي كل ساعة'),
          value: settings.salawatAlerts,
          onChanged: (v) => settings.setFlag('salawat', v),
        ),
        FutureBuilder(
          future: availableSounds(),
          builder: (context, snapshot) {
            const labels = {
              'adhan_1': 'المؤذن الأول',
              'adhan_2': 'المؤذن الثاني',
              'adhan_3': 'المؤذن الثالث',
            };
            final found = labels.keys
                .where((k) => snapshot.data?.contains(k) ?? false)
                .toList();
            if (found.isEmpty) {
              return const ListTile(
                  title: Text('صوت المؤذن'),
                  subtitle: Text('لم تُضف ملفات الأذان بعد'));
            }
            return Column(children: [
              ListTile(
                title: const Text('صوت المؤذن'),
                trailing: DropdownButton<String>(
                  value: found.contains(settings.muezzin)
                      ? settings.muezzin
                      : null,
                  items: [
                    for (final k in found)
                      DropdownMenuItem(value: k, child: Text(labels[k]!)),
                  ],
                  onChanged: (v) => settings.setMuezzin(v!),
                ),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.volume_up),
                label: const Text('جرّب الأذان'),
                onPressed: () => testAdhan(settings),
              ),
            ]);
          },
        ),
        const SizedBox(height: 16),
        const Text('مميزات قريباً'),
        const Card(
          child: ListTile(title: Text('القبلة'), trailing: Text('قريباً')),
        ),
        const Card(
          child:
              ListTile(title: Text('كتب إسلامية'), trailing: Text('قريباً')),
        ),
      ],
    ),
    );
  }
}
