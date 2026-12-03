import 'dart:async';

import 'package:flutter/material.dart';

import 'dates.dart';
import 'hadith.dart';
import 'prayer_card.dart';
import 'prayers.dart';
import 'sections.dart';
import 'settings.dart';
import 'settings_page.dart';

class Shell extends StatefulWidget {
  const Shell({super.key, required this.settings});
  final AppSettings settings;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سكينة'), centerTitle: true),
      body: switch (_index) {
        0 => HomePage(settings: widget.settings),
        1 => const SectionsPage(),
        _ => SettingsPage(settings: widget.settings),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.grid_view), label: 'الأقسام'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'الضبط'),
        ],
      ),
    );
  }
}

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

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '${weekdays[now.weekday - 1]} • ${hijriText(now)} • '
          '${gregorianText(now)}',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        NextPrayerCard(
          city: city.name,
          next: next,
          remaining: remaining,
          progress: progress,
          color: widget.settings.color,
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              for (final p in prayersFor(city, now))
                ListTile(
                  selected: p.name == next.name,
                  selectedTileColor: scheme.primaryContainer,
                  title: Text(p.name),
                  trailing: Text(formatTime(p.time),
                      style: const TextStyle(fontSize: 16)),
                ),
            ],
          ),
        ),
        const HadithCard(),
        const Padding(
          padding: EdgeInsets.all(24),
          child: Text('صدقة جارية لأبي وأمي وزوجتي وأهلي',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 18)),
        ),
      ],
    );
  }
}
