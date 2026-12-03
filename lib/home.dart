import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';

import 'prayers.dart';
import 'settings.dart';
import 'settings_page.dart';

const _weekdays = [
  'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'
];
const _months = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
];
const _hijriMonths = [
  'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى',
  'جمادى الآخرة', 'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة'
];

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
        1 => const ComingSoon(
            items: ['الأذكار', 'المصحف الشريف', 'إذاعة القرآن', 'التلاوات',
              'التاريخ', 'كتب إسلامية', 'القبلة']),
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

class ComingSoon extends StatelessWidget {
  const ComingSoon({super.key, required this.items});
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final item in items)
          Card(
            child: ListTile(title: Text(item), trailing: const Text('قريباً')),
          ),
      ],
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
    final hijri = HijriCalendar.fromDate(now);
    final scheme = Theme.of(context).colorScheme;
    String two(int n) => n.toString().padLeft(2, '0');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(colors: [
              widget.settings.color,
              Color.lerp(widget.settings.color, Colors.black, 0.5)!,
            ]),
          ),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Colors.white),
            textAlign: TextAlign.center,
            child: Column(
              children: [
                Text('${_weekdays[now.weekday - 1]} - ${city.name}'),
                Text('${hijri.hDay} ${_hijriMonths[hijri.hMonth - 1]} ${hijri.hYear} هـ'),
                Text('${now.day} ${_months[now.month - 1]} ${now.year} م'),
                const Divider(color: Colors.white24, height: 28),
                const Text('الصلاة القادمة'),
                Text(next.name,
                    style: const TextStyle(
                        fontSize: 36, fontWeight: FontWeight.bold)),
                Text(formatTime(next.time),
                    style: const TextStyle(fontSize: 20)),
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(8),
                  color: const Color(0xFFE8C77A),
                  backgroundColor: Colors.white24,
                ),
                const SizedBox(height: 8),
                Text('متبقي ${two(remaining.inHours)}:'
                    '${two(remaining.inMinutes % 60)}:'
                    '${two(remaining.inSeconds % 60)}'),
              ],
            ),
          ),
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
        const Card(
          child: ListTile(
            leading: Icon(Icons.menu_book),
            title: Text('حديث اليوم'),
            subtitle: Text('قريباً من صحيح البخاري'),
          ),
        ),
        const Padding(
          padding: EdgeInsets.all(24),
          child: Text('صدقة جارية لأبي وأمي وزوجتي وأهلي',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 18)),
        ),
      ],
    );
  }
}
