import 'dart:convert';

import 'package:flutter/services.dart';

import 'prayers.dart';
import 'settings.dart';

const native = MethodChannel('sakina/native');

Future<void> initNotifications() => native.invokeMethod('permission');

/// أسماء ملفات الصوت المضمّنة وقت البناء.
Future<Set<String>> availableSounds() async => {
      ...(jsonDecode(await rootBundle.loadString('assets/sounds.json'))
          as List)
          .cast<String>(),
    };

String _adhanSound(Set<String> sounds, AppSettings s, {bool fajr = false}) {
  bool usable(String v) => v.startsWith('content:') || sounds.contains(v);
  if (fajr && usable(s.fajrMuezzin)) return s.fajrMuezzin;
  return usable(s.muezzin) ? s.muezzin : '';
}

Future<void> testAdhan(AppSettings settings, {bool fajr = false}) async {
  await native.invokeMethod('play', {
    'title': 'تجربة صوت الأذان',
    'body': settings.city.name,
    'sound': _adhanSound(await availableSounds(), settings, fajr: fajr),
  });
}

Future<void> stopTest() => native.invokeMethod('stop');

/// يعيد جدولة تنبيهات الأسبوع القادم.
Future<void> reschedule(AppSettings settings) async {
  final sounds = await availableSounds();
  String has(String name) => sounds.contains(name) ? name : '';
  final now = DateTime.now();
  final items = <Map<String, Object>>[];

  void at(DateTime time, String title, String body, String sound,
      {bool adhan = false}) {
    if (!time.isAfter(now)) return;
    items.add({
      'at': time.millisecondsSinceEpoch,
      'title': title,
      'body': body,
      'sound': sound,
      'adhan': adhan,
    });
  }

  for (var day = 0; day < 7; day++) {
    final date = DateTime(now.year, now.month, now.day + day);
    for (final p in prayersFor(settings.city, date)) {
      if (p.name == 'الشروق') continue;
      if (settings.adhanAlerts) {
        at(p.time, 'حان الآن موعد أذان ${p.name}', settings.city.name,
            _adhanSound(sounds, settings, fajr: p.name == 'الفجر'),
            adhan: true);
      }
      if (settings.iqamaAlerts) {
        at(p.time.add(Duration(minutes: settings.iqamaMinutes)),
            'إقامة صلاة ${p.name}', 'قم إلى صلاتك', has('iqama'));
      }
    }
    // تذكير كل ساعة من ٩ صباحاً إلى ١٠ مساءً.
    if (settings.salawatAlerts) {
      for (var hour = 9; hour <= 22; hour++) {
        at(DateTime(date.year, date.month, date.day, hour), 'صلِّ على محمد',
            'اللهم صل وسلم على نبينا محمد', has('salawat'));
      }
    }
  }

  await native.invokeMethod('schedule', {'items': jsonEncode(items)});
}
