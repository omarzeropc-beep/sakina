import 'package:flutter/material.dart';

import 'about_page.dart';
import 'muezzin_settings.dart';
import 'settings.dart';
import 'settings_sections.dart';
import 'widgets_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    void open(Widget page) => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));

    Widget item(IconData icon, String title, String subtitle, Widget page) =>
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            leading: CircleAvatar(
              radius: 22,
              backgroundColor: scheme.primary,
              child: Icon(icon, color: scheme.onPrimary),
            ),
            title: Text(title,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.bold)),
            subtitle: Text(subtitle),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => open(page),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('الضبط')),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        // قائمة المدن مع البحث
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: LayoutBuilder(
            builder: (context, box) => DropdownMenu<String>(
              width: box.maxWidth,
              menuHeight: 360,
              label: const Text('المدينة'),
              leadingIcon: const Icon(Icons.location_on_outlined),
              enableFilter: true,
              requestFocusOnTap: true,
              initialSelection: settings.city.name,
              dropdownMenuEntries: [
                for (final c in cities)
                  DropdownMenuEntry(value: c.name, label: c.name),
              ],
              onSelected: (name) {
                if (name != null) settings.setCity(name);
              },
            ),
          ),
        ),
        item(Icons.palette_outlined, 'المظهر والألوان', 'فاتح، داكن، وألوان',
            AppearancePage(settings: settings)),
        item(Icons.volume_up_outlined, 'صوت الأذان', 'اختيار المؤذن',
            MuezzinPage(settings: settings)),
        item(Icons.mosque_outlined, 'الأذان وشاشة الصلاة',
            'التنبيه والشاشة عند وقت الصلاة', AdhanOptionsPage(settings: settings)),
        item(Icons.timer_outlined, 'الإقامة', 'لكل صلاة على حدة',
            IqamaPage(settings: settings)),
        item(Icons.favorite_outline, 'الصلاة على النبي',
            'عدد المرات ووقت النوم', SalawatPage(settings: settings)),
        item(Icons.widgets_outlined, 'الودجيت', 'الإضافة والألوان',
            const WidgetsPage()),
        item(Icons.info_outline, 'عن التطبيق', 'سكينة • صدقة جارية',
            const AboutPage()),
      ]),
    );
  }
}
