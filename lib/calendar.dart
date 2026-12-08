import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';

import 'dates.dart';
import 'history.dart';

// (الشهر الهجري، اليوم، المناسبة)
const _occasions = [
  (1, 1, 'رأس السنة الهجرية'),
  (1, 10, 'يوم عاشوراء'),
  (9, 1, 'أول رمضان'),
  (10, 1, 'عيد الفطر'),
  (12, 9, 'يوم عرفة'),
  (12, 10, 'عيد الأضحى'),
];

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  bool _hijri = true;
  int _offset = 0;

  Widget _history(int month, int day) {
    final (today, events) = eventsFor(month, day);
    final scheme = Theme.of(context).colorScheme;
    if (events.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.history_edu, color: scheme.primary),
            const SizedBox(width: 8),
            Text(
                today
                    ? 'حدث في مثل هذا اليوم'
                    : 'من أحداث شهر ${hijriMonths[month - 1]}',
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.bold)),
          ]),
          for (final (m, d, text) in events)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                  '• ${d == 0 || today ? '' : '$d ${hijriMonths[m - 1]}: '}$text'),
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final h = HijriCalendar.fromDate(today);
    final scheme = Theme.of(context).colorScheme;

    late final String title;
    late final DateTime firstDay;
    late final int length;
    if (_hijri) {
      final months = h.hYear * 12 + h.hMonth - 1 + _offset;
      final y = months ~/ 12, m = months % 12 + 1;
      title = '${hijriMonths[m - 1]} $y هـ';
      firstDay = HijriCalendar().hijriToGregorian(y, m, 1);
      length = HijriCalendar().getDaysInMonth(y, m);
    } else {
      firstDay = DateTime(today.year, today.month + _offset, 1);
      title = '${gregorianMonths[firstDay.month - 1]} ${firstDay.year} م';
      length = DateTime(firstDay.year, firstDay.month + 1, 0).day;
    }
    final blanks = firstDay.weekday % 7; // الأسبوع يبدأ بالأحد

    final upcoming = [
      for (var y = h.hYear; y <= h.hYear + 1; y++)
        for (final (m, d, name) in _occasions)
          (name, HijriCalendar().hijriToGregorian(y, m, d)),
    ].where((o) => !o.$2.isBefore(todayDate)).take(6).toList();

    const gold = Color(0xFFE8C77A);
    DateTime dateOf(int day) =>
        DateTime(firstDay.year, firstDay.month, firstDay.day + day - 1);

    Widget cell(int day) {
      final date = dateOf(day);
      final isToday = DateUtils.isSameDay(date, today);
      final other = _hijri ? date.day : HijriCalendar.fromDate(date).hDay;
      final occasion = upcoming.any((o) => DateUtils.isSameDay(o.$2, date));
      return Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isToday
              ? scheme.primary
              : date.weekday == DateTime.friday
                  ? scheme.primary.withValues(alpha: 0.1)
                  : null,
          borderRadius: BorderRadius.circular(12),
          border: occasion ? Border.all(color: gold, width: 2) : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('$day',
                style: TextStyle(
                    fontSize: 17,
                    height: 1.2,
                    fontWeight: FontWeight.bold,
                    color: isToday ? scheme.onPrimary : null)),
            Text('$other',
                style: TextStyle(
                    fontSize: 10,
                    height: 1.2,
                    color: isToday ? gold : scheme.onSurfaceVariant)),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('التقويم')),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: LinearGradient(colors: [
              scheme.primary,
              Color.lerp(scheme.primary, Colors.black, 0.55)!,
            ]),
          ),
          child: Column(children: [
            Text(weekdays[today.weekday - 1],
                style: const TextStyle(color: Colors.white70)),
            Text(hijriText(today),
                style: const TextStyle(
                    color: gold, fontSize: 24, fontWeight: FontWeight.bold)),
            Text(gregorianText(today),
                style: const TextStyle(color: Colors.white)),
          ]),
        ),
        const SizedBox(height: 10),
        _history(h.hMonth, h.hDay),
        const SizedBox(height: 10),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('هجري')),
            ButtonSegment(value: false, label: Text('ميلادي')),
          ],
          selected: {_hijri},
          onSelectionChanged: (s) => setState(() {
            _hijri = s.first;
            _offset = 0;
          }),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(children: [
              Row(children: [
                IconButton(
                    tooltip: 'السابق',
                    icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                    onPressed: () => setState(() => _offset--)),
                Expanded(
                  child: Text(title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.bold)),
                ),
                IconButton(
                    tooltip: 'التالي',
                    icon: const Icon(Icons.arrow_forward_ios, size: 18),
                    onPressed: () => setState(() => _offset++)),
              ]),
              GridView.count(
                padding: EdgeInsets.zero,
                crossAxisCount: 7,
                childAspectRatio: 0.85,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final d in ['أحد', 'إثنين', 'ثلاثاء', 'أربعاء', 'خميس',
                      'جمعة', 'سبت'])
                    Center(
                      child: FittedBox(
                        child: Text(d,
                            style: TextStyle(
                                color: scheme.primary,
                                fontWeight: FontWeight.bold)),
                      ),
                    ),
                  for (var i = 0; i < blanks; i++) const SizedBox(),
                  for (var d = 1; d <= length; d++) cell(d),
                ],
              ),
            ]),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Text('المناسبات القادمة',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        for (final (name, date) in upcoming)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  '${DateUtils.dateOnly(date).difference(todayDate).inDays}\nيوم',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onPrimary, height: 1.2),
                ),
              ),
              title: Text(name,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${hijriText(date)}\n${gregorianText(date)}'),
            ),
          ),
        const Text('التواريخ الهجرية تقديرية وقد تختلف بحسب رؤية الهلال.',
            textAlign: TextAlign.center),
      ]),
    );
  }
}
