import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';

import 'dates.dart';

/// تاريخ اليوم: رقم اليوم الهجري كبير ثم التفاصيل.
class DateBanner extends StatelessWidget {
  const DateBanner({super.key, required this.now});
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final h = HijriCalendar.fromDate(now);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text('${h.hDay}',
                style: const TextStyle(
                    color: Color(0xFFE8C77A),
                    fontSize: 30,
                    fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(weekdays[now.weekday - 1],
                    style: TextStyle(color: scheme.primary)),
                Text('${hijriMonths[h.hMonth - 1]} ${h.hYear} هـ',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
                Text(gregorianText(now),
                    style: TextStyle(color: scheme.onSurfaceVariant)),
              ],
            ),
          ),
          Icon(Icons.calendar_month, color: scheme.primary),
        ]),
      ),
    );
  }
}
