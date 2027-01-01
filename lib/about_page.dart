import 'package:flutter/material.dart';

import 'notifications.dart';
import 'share_app.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const gold = Color(0xFFE8C77A);
    const soon = [
      (Icons.local_library_outlined, 'كتب إسلامية'),
      (Icons.explore_outlined, 'القبلة'),
      (Icons.emoji_events_outlined, 'تحديات إسلامية'),
      (Icons.auto_awesome_outlined, 'المزيد قريباً'),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('عن التطبيق')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF12604F), Color(0xFF041A1C)],
            ),
          ),
          child: Column(children: [
            Image.asset('assets/logo.png', height: 130),
            const Text('سكينة',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.bold)),
            const Text('صدقة جارية لي ولأهلي',
                style: TextStyle(color: gold, fontSize: 19)),
          ]),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 10),
          child: Text('الإصدار $appVersion', textAlign: TextAlign.center),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('مميزات تصل قريباً',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        GridView.count(
          crossAxisCount: 2,
          childAspectRatio: 1.7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final (icon, name) in soon)
              Card(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: scheme.primary, size: 32),
                    Text(name),
                  ],
                ),
              ),
          ],
        ),
        TextButton.icon(
          icon: const Icon(Icons.privacy_tip_outlined),
          label: const Text('سياسة الخصوصية'),
          onPressed: () => native.invokeMethod('openUrl', {
            'url':
                'https://github.com/omarzeropc-beep/sakina/blob/play-store/PRIVACY.md'
          }),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(children: [
              const Text('تطوير التطبيق'),
              const Text('Omar Hussein',
                  textDirection: TextDirection.ltr,
                  style:
                      TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF1FA855),
                    foregroundColor: Colors.white),
                icon: const Icon(Icons.chat),
                label: const Text('واتساب 01155376650',),
                onPressed: () => native.invokeMethod(
                    'openUrl', {'url': 'https://wa.me/201155376650'}),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
