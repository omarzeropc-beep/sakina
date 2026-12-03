import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'prayers.dart';
import 'settings.dart';

final _plugin = FlutterLocalNotificationsPlugin();

Future<void> initNotifications() async {
  tzdata.initializeTimeZones();
  await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher')));
  final android = _plugin.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>();
  await android?.requestNotificationsPermission();
}

/// أسماء ملفات الصوت المضمّنة وقت البناء.
Future<Set<String>> availableSounds() async => {
      ...(jsonDecode(await rootBundle.loadString('assets/sounds.json'))
          as List)
          .cast<String>(),
    };

// صوت قناة أندرويد لا يتغير بعد إنشائها، لذلك لكل صوت قناة.
NotificationDetails _details(String id, String name, [String? sound]) =>
    NotificationDetails(
        android: AndroidNotificationDetails(
      sound == null ? id : '${id}_${sound.split('/').last}',
      name,
      importance: Importance.max,
      priority: Priority.high,
      sound: sound == null
          ? null
          : sound.startsWith('content:')
              ? UriAndroidNotificationSound(sound)
              : RawResourceAndroidNotificationSound(sound),
      audioAttributesUsage: sound == null
          ? AudioAttributesUsage.notification
          : AudioAttributesUsage.alarm,
    ));

String? _adhanSound(Set<String> sounds, AppSettings s, {bool fajr = false}) {
  bool usable(String v) => v.startsWith('content:') || sounds.contains(v);
  if (fajr && usable(s.fajrMuezzin)) return s.fajrMuezzin;
  return usable(s.muezzin) ? s.muezzin : null;
}

Future<void> testAdhan(AppSettings settings, {bool fajr = false}) async {
  final sound =
      _adhanSound(await availableSounds(), settings, fajr: fajr);
  await _plugin.cancel(2000);
  await _plugin.show(2000, 'تجربة صوت الأذان', settings.city.name,
      _details('adhan', 'الأذان', sound));
}

Future<void> stopTest() => _plugin.cancel(2000);

/// يعيد جدولة تنبيهات الأسبوع القادم. أصوات الأذان تضاف لاحقاً.
Future<void> reschedule(AppSettings settings) async {
  await _plugin.cancelAll();
  final sounds = await availableSounds();
  String? has(String name) => sounds.contains(name) ? name : null;
  final now = DateTime.now();
  var id = 0;

  Future<void> at(DateTime time, String title, String body, String channel,
      String channelName, String? sound) async {
    id++;
    if (!time.isAfter(now)) return;
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(time, tz.UTC),
      _details(channel, channelName, sound),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  for (var day = 0; day < 7; day++) {
    final date = DateTime(now.year, now.month, now.day + day);
    for (final p in prayersFor(settings.city, date)) {
      if (p.name == 'الشروق') continue;
      if (settings.adhanAlerts) {
        await at(p.time, 'حان الآن موعد أذان ${p.name}', settings.city.name,
            'adhan', 'الأذان',
            _adhanSound(sounds, settings, fajr: p.name == 'الفجر'));
      }
      if (settings.iqamaAlerts) {
        await at(p.time.add(Duration(minutes: settings.iqamaMinutes)),
            'إقامة صلاة ${p.name}', 'قم إلى صلاتك', 'iqama', 'الإقامة',
            has('iqama'));
      }
    }
  }

  if (settings.salawatAlerts) {
    await _plugin.periodicallyShow(
      1000,
      'صلِّ على محمد',
      'اللهم صل وسلم على نبينا محمد',
      RepeatInterval.hourly,
      _details('salawat', 'الصلاة على النبي', has('salawat')),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}
