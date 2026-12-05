import 'package:flutter/material.dart';

import 'muezzin_settings.dart';
import 'settings.dart';
import 'widgets_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.settings});
  final AppSettings settings;

  void _open(BuildContext context, String title,
      List<Widget> Function(BuildContext) children) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ListenableBuilder(
        listenable: settings,
        builder: (context, _) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: ListView(
              padding: const EdgeInsets.all(16), children: children(context)),
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Widget item(IconData icon, String title, String subtitle,
            VoidCallback onTap) =>
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            leading: CircleAvatar(
              radius: 24,
              backgroundColor: scheme.primary,
              child: Icon(icon, color: scheme.onPrimary),
            ),
            title: Text(title,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.bold)),
            subtitle: Text(subtitle),
            trailing: const Icon(Icons.chevron_left),
            onTap: onTap,
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('الضبط')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          item(
              Icons.location_on_outlined,
              'المدينة',
              settings.city.name,
              () => _open(
                  context,
                  'المدينة',
                  (context) => [
                        for (final c in cities)
                          Card(
                            child: ListTile(
                              title: Text(c.name),
                              trailing: c.name == settings.city.name
                                  ? const Icon(Icons.check_circle)
                                  : null,
                              onTap: () => settings.setCity(c.name),
                            ),
                          ),
                      ])),
          item(
              Icons.palette_outlined,
              'المظهر والألوان',
              settings.themeMode == ThemeMode.dark ? 'داكن' : 'فاتح',
              () => _open(context, 'المظهر والألوان', (context) => [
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
                  ])),
          item(Icons.volume_up_outlined, 'المؤذن', 'صوت الأذان ومكتبة الأذان',
              () => _open(context, 'المؤذن',
                  (context) => [MuezzinSettings(settings: settings)])),
          item(Icons.notifications_active_outlined, 'التنبيهات',
              'الأذان والإقامة والصلاة على النبي',
              () => _open(context, 'التنبيهات', (context) => [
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
                  ])),
          item(
              Icons.widgets_outlined,
              'الودجيت',
              'الإضافة إلى الشاشة الرئيسية والألوان',
              () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const WidgetsPage()))),
          item(
              Icons.info_outline,
              'عن التطبيق',
              'صدقة جارية • قريباً: القبلة والكتب',
              () => _open(context, 'عن التطبيق', (context) => [
                    Image.asset('assets/logo.png', height: 160),
                    const Text(
                      'سكينة\nصدقة جارية لأبي وأمي وزوجتي وأهلي\n'
                      'تطوير التطبيق: Omar Hussein\n\n'
                      'قريباً: القبلة، كتب إسلامية',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 18, height: 2),
                    ),
                  ])),
        ],
      ),
    );
  }
}
