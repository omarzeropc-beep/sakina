import 'package:adhan/adhan.dart';

import 'settings.dart';

class Prayer {
  const Prayer(this.name, this.time);
  final String name;
  final DateTime time;
}

/// الفجر، الشروق، الظهر، العصر، المغرب، العشاء
List<Prayer> prayersFor(City city, DateTime day) {
  final params = city.method.getParameters()..madhab = Madhab.shafi;
  final t = PrayerTimes(
    Coordinates(city.lat, city.lng),
    DateComponents.from(day),
    params,
  );
  return [
    Prayer('الفجر', t.fajr),
    Prayer('الشروق', t.sunrise),
    Prayer('الظهر', t.dhuhr),
    Prayer('العصر', t.asr),
    Prayer('المغرب', t.maghrib),
    Prayer('العشاء', t.isha),
  ];
}

/// الصلاة السابقة والقادمة (الشروق ليس صلاة).
(Prayer, Prayer) previousAndNext(City city, DateTime now) {
  final all = [
    for (var offset = -1; offset <= 1; offset++)
      ...prayersFor(city, DateTime(now.year, now.month, now.day + offset)),
  ].where((p) => p.name != 'الشروق').toList();
  final i = all.indexWhere((p) => p.time.isAfter(now));
  return (all[i - 1], all[i]);
}

String formatTime(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m ${t.hour < 12 ? 'ص' : 'م'}';
}
