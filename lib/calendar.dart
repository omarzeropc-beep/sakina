import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';

import 'dates.dart';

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
    ].where((o) => !o.$2.isBefore(todayDate)).take(6);

    return Scaffold(
      appBar: AppBar(title: const Text('التاريخ')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(hijriText(today),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall),
        Text(gregorianText(today), textAlign: TextAlign.center),
        const SizedBox(height: 16),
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
        Row(children: [
          IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () => setState(() => _offset--)),
          Expanded(child: Text(title, textAlign: TextAlign.center)),
          IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () => setState(() => _offset++)),
        ]),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final d in ['أحد', 'إثن', 'ثلا', 'أرب', 'خمي', 'جمع', 'سبت'])
              Center(child: Text(d)),
            for (var i = 0; i < blanks; i++) const SizedBox(),
            for (var d = 1; d <= length; d++)
              Center(
                child: CircleAvatar(
                  backgroundColor: DateUtils.isSameDay(
                          DateTime(firstDay.year, firstDay.month,
                              firstDay.day + d - 1),
                          today)
                      ? scheme.primaryContainer
                      : Colors.transparent,
                  child: Text('$d'),
                ),
              ),
          ],
        ),
        const Divider(),
        const Text('المناسبات القادمة'),
        for (final (name, date) in upcoming)
          Card(
            child: ListTile(
              title: Text(name),
              subtitle: Text('${hijriText(date)}\n${gregorianText(date)}'),
              trailing: Text(
                  'بعد ${DateUtils.dateOnly(date).difference(todayDate).inDays}'
                  ' يوم'),
            ),
          ),
        const Text('التواريخ الهجرية تقديرية وقد تختلف بحسب رؤية الهلال.',
            textAlign: TextAlign.center),
      ]),
    );
  }
}
