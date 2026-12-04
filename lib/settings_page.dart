import 'package:flutter/material.dart';

import 'muezzin_settings.dart';
import 'settings.dart';
import 'widgets_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Widget group(String title, IconData icon, List<Widget> children) => Card(
          margin: const EdgeInsets.only(bottom: 14),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22)),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: scheme.primaryContainer,
                    child: Icon(icon,
                        size: 20, color: scheme.onPrimaryContainer),
                  ),
                  const SizedBox(width: 10),
                  Text(title,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold)),
                ]),
              ),
              const SizedBox(height: 8),
              ...children,
            ]),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('الضبط')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          group('الموقع', Icons.location_on_outlined, [
            ListTile(
              title: const Text('المدينة'),
              trailing: DropdownButton<String>(
                value: settings.city.name,
                items: [
                  for (final c in cities)
                    DropdownMenuItem(value: c.name, child: Text(c.name)),
                ],
                onChanged: (name) => settings.setCity(name!),
              ),
            ),
          ]),
          group('المظهر', Icons.palette_outlined, [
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
              selected: {settings.themeMode},
              onSelectionChanged: (s) => settings.setThemeMode(s.first),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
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
          ]),
          group('صوت المؤذن', Icons.volume_up_outlined,
              [MuezzinSettings(settings: settings)]),
          group('التنبيهات', Icons.notifications_active_outlined, [
            SwitchListTile(
              title: const Text('الأذان'),
              value: settings.adhanAlerts,
              onChanged: (v) => settings.setFlag('adhan', v),
            ),
            SwitchListTile(
              title: const Text('الإقامة'),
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
              title: const Text('الصلاة على النبي'),
              subtitle: const Text('كل ساعة من ٩ صباحاً إلى ١٠ مساءً'),
              value: settings.salawatAlerts,
              onChanged: (v) => settings.setFlag('salawat', v),
            ),
          ]),
          group('الودجيت', Icons.widgets_outlined, [
            ListTile(
              title: const Text('إضافة ودجيت إلى الشاشة الرئيسية'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const WidgetsPage())),
            ),
          ]),
          group('قريباً', Icons.hourglass_empty, const [
            ListTile(leading: Icon(Icons.explore_outlined), title: Text('القبلة')),
            ListTile(
                leading: Icon(Icons.local_library_outlined),
                title: Text('كتب إسلامية')),
          ]),
        ],
      ),
    );
  }
}
