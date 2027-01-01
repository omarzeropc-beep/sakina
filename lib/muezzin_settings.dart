import 'package:flutter/material.dart';

import 'adhan_library.dart';
import 'notifications.dart';
import 'settings.dart';

const _labels = {
  'adhan_khalaf_1': 'أحمد خلف (1)',
  'adhan_khalaf_2': 'أحمد خلف (2)',
  'adhan_prophet_mosque': 'المسجد النبوي',
  'adhan_sabah_fakhri': 'صباح فخري',
  'adhan_azan_andrewler': 'أندرولر',
  'adhan_beautiful_adhan': 'آدم',
  'fajr_khalaf_fajr': 'أحمد خلف',
  'fajr_malmo_fajr': 'مسجد مالمو',
};

class MuezzinPage extends StatelessWidget {
  const MuezzinPage({super.key, required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: settings,
        builder: (context, _) => Scaffold(
          appBar: AppBar(title: const Text('صوت الأذان')),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            const Card(
              child: ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('الصوت المختار هنا هو الذي يؤذن به التطبيق'),
                subtitle: Text(bool.fromEnvironment('PLAY_STORE')
                    ? 'اختر من القائمة'
                    : 'اختر من القائمة، أو افتح مكتبة الأذان لأصوات أكثر'),
              ),
            ),
            MuezzinSettings(settings: settings),
          ]),
        ),
      );
}

class MuezzinSettings extends StatelessWidget {
  const MuezzinSettings({super.key, required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: Future.wait([availableSounds(), downloadedAdhans()]),
      builder: (context, snapshot) {
        final sounds =
            (snapshot.data?[0] as Set<String>?) ?? const <String>{};
        final saved = (snapshot.data?[1] as List<DownloadedAdhan>?) ??
            const <DownloadedAdhan>[];
        final names = {
          ..._labels,
          for (final d in saved) d.uri: d.name,
        };

        Widget picker(String title, String prefix, String value,
            ValueChanged<String> onChanged, bool fajr) {
          final found = [
            ...sounds.where((k) => k.startsWith(prefix)),
            for (final d in saved)
              if (d.fajr == fajr) d.uri,
          ];
          return ListTile(
            title: Text(title),
            subtitle: DropdownButton<String>(
              isExpanded: true,
              value: found.contains(value) ? value : null,
              items: [
                for (final k in found)
                  DropdownMenuItem(value: k, child: Text(names[k] ?? k, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => onChanged(v!),
            ),
            trailing: IconButton(
              tooltip: 'جرّب',
              icon: const Icon(Icons.volume_up),
              onPressed: () => testAdhan(settings, fajr: fajr),
            ),
          );
        }

        return Column(children: [
          // نسخة جوجل بلاي بدون مكتبة التحميل (حقوق التسجيلات).
          if (!const bool.fromEnvironment('PLAY_STORE'))
          FilledButton.icon(
            icon: const Icon(Icons.library_music),
            label: const Text('مكتبة الأذان (اختيار أصوات أكثر)'),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => AdhanLibraryPage(settings: settings))),
          ),
          picker('أذان الصلوات', 'adhan_', settings.muezzin,
              settings.setMuezzin, false),
          picker('أذان الفجر', 'fajr_', settings.fajrMuezzin,
              settings.setFajrMuezzin, true),
          TextButton.icon(
            icon: const Icon(Icons.stop),
            label: const Text('إيقاف التجربة'),
            onPressed: stopTest,
          ),
          const ExpansionTile(
            title: Text('حقوق التسجيلات'),
            childrenPadding: EdgeInsets.all(12),
            children: [
              Text(
                'Ahmed Khalaf (CC BY 4.0) • ejaz215, Prophet\'s Mosque '
                '(CC BY 3.0) • Islamic Center Malmö (CC BY 3.0) • Andrewler '
                '(CC BY-SA 4.0) • Adam-synagda (CC0) • Sabah Fakhri (Public '
                'domain, Wikimedia Commons).\nConverted to MP3, normalised and '
                'trimmed. Via github.com/andoria43/andoria-adhan-content and '
                'Wikimedia Commons.',
                textDirection: TextDirection.ltr,
              ),
            ],
          ),
        ]);
      },
    );
  }
}
