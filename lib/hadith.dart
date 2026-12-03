import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

class Hadith {
  const Hadith(this.number, this.text);
  final num number;
  final String text;

  String get source => 'صحيح البخاري، رقم $number';
}

List<Hadith>? _cache;

Future<List<Hadith>> loadHadiths() async => _cache ??= [
      for (final h in jsonDecode(
          await rootBundle.loadString('assets/hadith.json')) as List)
        Hadith(h['n'] as num, h['t'] as String),
    ];

Hadith hadithFor(List<Hadith> all, DateTime day) {
  final days = DateTime.utc(day.year, day.month, day.day)
          .millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  return all[days % all.length];
}

class HadithCard extends StatelessWidget {
  const HadithCard({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FutureBuilder(
      future: loadHadiths(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox(height: 80);
        final h = hadithFor(snapshot.data!, DateTime.now());
        return Card(
          color: scheme.secondaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(children: [
              const Text('حديث اليوم',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Text(h.text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontFamily: 'AmiriQuran', fontSize: 19, height: 2)),
              const SizedBox(height: 8),
              Text(h.source, style: TextStyle(color: scheme.primary)),
              const SizedBox(height: 8),
              // يفتح قائمة المشاركة، ومنها: واتساب ← حالتي
              FilledButton.icon(
                icon: const Icon(Icons.share),
                label: const Text('مشاركة لحالة واتساب'),
                onPressed: () => SharePlus.instance.share(ShareParams(
                    text: 'حديث اليوم\n\n${h.text}\n\n${h.source}\n'
                        'من تطبيق سكينة')),
              ),
            ]),
          ),
        );
      },
    );
  }
}
