import 'package:flutter/material.dart';

import 'about_page.dart';
import 'city_picker.dart';
import 'muezzin_settings.dart';
import 'settings.dart';
import 'settings_sections.dart';
import 'share_app.dart';
import 'whats_new.dart';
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
          padding: const EdgeInsets.only(bottom: 6),
          child: LayoutBuilder(
            builder: (context, box) => DropdownMenu<String>(
              key: ValueKey(settings.city.name),
              width: box.maxWidth,
              menuHeight: 360,
              label: const Text('المدينة'),
              leadingIcon: const Icon(Icons.location_on_outlined),
              enableFilter: true,
              requestFocusOnTap: true,
              initialSelection:
                  settings.usingGps ? null : settings.listCity.name,
              hintText: settings.usingGps ? settings.city.name : null,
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
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: FilledButton.tonalIcon(
            icon: const Icon(Icons.my_location),
            label: Text(settings.usingGps
                ? '${settings.city.name} (تحديث)'
                : 'تحديد موقعي بالـ GPS'),
            onPressed: () => useGps(context, settings),
          ),
        ),
        item(Icons.calculate_outlined, 'طريقة الحساب', 'المواقيت ووقت العصر',
            CalculationPage(settings: settings)),
        item(Icons.menu_book_outlined, 'تذكير الأذكار', 'الصباح والمساء',
            AdhkarReminderPage(settings: settings)),
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: SwitchListTile(
            secondary: const Icon(Icons.vibration),
            title: const Text('الاهتزاز'),
            subtitle: const Text('مع التنبيهات وعداد التسبيح'),
            value: settings.vibration,
            onChanged: (v) => settings.setFlag('vibration', v),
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
        item(Icons.new_releases_outlined, 'ما الجديد', 'مميزات الإصدار $appVersion',
            const WhatsNewPage()),
        item(Icons.info_outline, 'عن التطبيق', 'سكينة • صدقة جارية',
            const AboutPage()),
        const ShareAppCard(),
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text('الإصدار $appVersion', textAlign: TextAlign.center),
        ),
      ]),
    );
  }
}
