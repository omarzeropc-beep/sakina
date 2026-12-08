import 'dart:async';

import 'package:flutter/material.dart';

import 'city_picker.dart';
import 'date_banner.dart';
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

    return Scaffold(
      appBar: AppBar(title: const Text('سكينة'), centerTitle: true),
      body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DateBanner(now: now),
        const SizedBox(height: 12),
        NextPrayerCard(
          city: city.name,
          next: next,
          remaining: remaining,
          progress: progress,
          color: widget.settings.color,
          onCityTap: () => showCityPicker(context, widget.settings),
        ),
        const SizedBox(height: 12),
        SegmentedButton<bool>(
          showSelectedIcon: false,
          style: const ButtonStyle(visualDensity: VisualDensity.compact),
          segments: const [
            ButtonSegment(
                value: false,
                icon: Icon(Icons.view_agenda_outlined),
                label: Text('المئذنة')),
            ButtonSegment(
                value: true,
                icon: Icon(Icons.view_week_outlined),
                label: Text('الأفق')),
          ],
          selected: {widget.settings.horizontalTimes},
          onSelectionChanged: (s) async {
            await widget.settings.setFlag('horizontalTimes', s.first);
            if (mounted) setState(() {});
          },
        ),
        const SizedBox(height: 10),
        TimesList(
            prayers: prayersFor(city, now),
            next: next,
            horizontal: widget.settings.horizontalTimes),
        const HadithCard(),
      ],
    ),
    );
  }
}
