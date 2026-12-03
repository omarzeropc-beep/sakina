import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'dates.dart';
import 'hadith.dart';
import 'prayers.dart';
import 'settings.dart';

/// بيانات ٣٠ يوماً تقرأها الودجيت من أندرويد.
Future<void> saveWidgetData(AppSettings settings) async {
  final hadiths = await loadHadiths();
  final now = DateTime.now();
  final days = <String, dynamic>{};
  for (var i = 0; i < 30; i++) {
    final d = DateTime(now.year, now.month, now.day + i);
    final h = hadithFor(hadiths, d);
    final key = '${d.year}-${d.month}-${d.day}';
    days[key] = {
      'prayers': [
        for (final p in prayersFor(settings.city, d))
          [p.name, formatTime(p.time), p.time.millisecondsSinceEpoch],
      ],
      'weekday': weekdays[d.weekday - 1],
      'hijri': hijriText(d),
      'greg': gregorianText(d),
      'hadith': '${h.text}\n${h.source}',
    };
  }
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(
      'widget_data', jsonEncode({'city': settings.city.name, 'days': days}));
}
