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
    'adhan': true,
    'screen': settings.adhanScreen,
    'quiet': false,
    'vibrate': settings.vibration,
  });
}

Future<void> testSalawat(bool soundOnly, bool vibrate, bool inSilent) async {
  await native.invokeMethod('play', {
    'title': 'صلِّ على محمد',
    'body': 'اللهم صل وسلم على نبينا محمد',
    'sound': (await availableSounds()).contains('salawat') ? 'salawat' : '',
    'adhan': false,
    'screen': false,
    'quiet': soundOnly,
    'vibrate': vibrate,
    'silent': inSilent,
    'salawat': true,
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
      {bool adhan = false,
      bool quiet = false,
      bool notify = false,
      bool salawat = false}) {
    if (!time.isAfter(now)) return;
    items.add({
      'at': time.millisecondsSinceEpoch,
      'title': title,
      'body': body,
      'sound': sound,
      'adhan': adhan,
      'screen': adhan && settings.adhanScreen,
      'quiet': quiet,
      'notify': notify,
      'salawat': salawat,
      'silent': salawat && settings.salawatInSilent,
      'vibrate': settings.vibration,
    });
  }

  for (var day = 0; day < 7; day++) {
    final date = DateTime(now.year, now.month, now.day + day);
    final prayers = prayersFor(settings.city, date)
        .where((p) => p.name != 'الشروق')
        .toList();
    for (var i = 0; i < prayers.length; i++) {
      final p = prayers[i];
      if (settings.adhanAlerts) {
        at(p.time, 'حان الآن موعد أذان ${p.name}', settings.city.name,
            _adhanSound(sounds, settings, fajr: i == 0),
            adhan: true);
      }
      if (settings.iqamaEnabled(i)) {
        at(p.time.add(Duration(minutes: settings.iqamaMinutes(i))),
            'إقامة صلاة ${p.name}', 'قم إلى صلاتك', has('iqama'));
      }
    }
    DateTime clock(int minutes) =>
        DateTime(date.year, date.month, date.day, 0, minutes);
    if (settings.morningAdhkar) {
      at(clock(settings.morningTime), 'أذكار الصباح', 'حان وقت أذكار الصباح', '',
          notify: true);
    }
    if (settings.eveningAdhkar) {
      at(clock(settings.eveningTime), 'أذكار المساء', 'حان وقت أذكار المساء', '',
          notify: true);
    }
    if (settings.salawatAlerts) {
      // توزيع المرات على ساعات الاستيقاظ.
      final start = settings.sleepEnabled ? settings.sleepTo : 0;
      var length = settings.sleepEnabled
          ? (settings.sleepFrom - settings.sleepTo + 1440) % 1440
          : 1440;
      if (length == 0) length = 1440;
      for (var i = 0; i < settings.salawatCount; i++) {
        final minute =
            start + (length * (i + 0.5) / settings.salawatCount).floor();
        at(DateTime(date.year, date.month, date.day, 0, minute),
            'صلِّ على محمد', 'اللهم صل وسلم على نبينا محمد', has('salawat'),
            quiet: settings.salawatMode == 1,
            notify: settings.salawatMode == 2,
            salawat: true);
      }
    }
  }

  await native.invokeMethod('schedule', {'items': jsonEncode(items)});
}
