import 'dart:async';

import 'package:flutter/material.dart';

import 'dates.dart';
import 'hadith.dart';
import 'prayer_card.dart';
import 'prayers.dart';
import 'settings.dart';
import 'times_list.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.settings});
  final AppSettings settings;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
        const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final city = widget.settings.city;
    final (previous, next) = previousAndNext(city, now);
    final remaining = next.time.difference(now);
    final progress = now.difference(previous.time).inSeconds /
        next.time.difference(previous.time).inSeconds;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('سكينة'), centerTitle: true),
      body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(children: [
          for (final (top, bottom) in [
            (weekdays[now.weekday - 1], gregorianText(now)),
            ('التاريخ الهجري', hijriText(now)),
          ])
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(children: [
                    Text(top, style: TextStyle(color: scheme.primary)),
                    FittedBox(
                      child: Text(bottom,
                          style:
                              const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ]),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 12),
        NextPrayerCard(
          city: city.name,
          next: next,
          remaining: remaining,
          progress: progress,
          color: widget.settings.color,
        ),
        const SizedBox(height: 12),
        TimesList(prayers: prayersFor(city, now), next: next),
        const HadithCard(),
        const Padding(
          padding: EdgeInsets.all(24),
          child: Text('صدقة جارية لأبي وأمي وزوجتي وأهلي',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 18)),
        ),
      ],
    ),
    );
  }
}
