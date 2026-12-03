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

NotificationDetails _details(String id, String name) => NotificationDetails(
    android: AndroidNotificationDetails(id, name,
        importance: Importance.max, priority: Priority.high));

/// يعيد جدولة تنبيهات الأسبوع القادم. أصوات الأذان تضاف لاحقاً.
Future<void> reschedule(AppSettings settings) async {
  await _plugin.cancelAll();
  final now = DateTime.now();
  var id = 0;

  Future<void> at(DateTime time, String title, String body, String channel,
      String channelName) async {
    id++;
    if (!time.isAfter(now)) return;
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(time, tz.UTC),
      _details(channel, channelName),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  for (var day = 0; day < 7; day++) {
    final date = DateTime(now.year, now.month, now.day + day);
    for (final p in prayersFor(settings.city, date)) {
      if (p.name == 'الشروق') continue;
      if (settings.adhanAlerts) {
        await at(p.time, 'حان الآن موعد أذان ${p.name}', settings.city.name,
            'adhan', 'الأذان');
      }
      if (settings.iqamaAlerts) {
        await at(p.time.add(Duration(minutes: settings.iqamaMinutes)),
            'إقامة صلاة ${p.name}', 'قم إلى صلاتك', 'iqama', 'الإقامة');
      }
    }
  }

  if (settings.salawatAlerts) {
    await _plugin.periodicallyShow(
      1000,
      'صلِّ على محمد',
      'اللهم صل وسلم على نبينا محمد',
      RepeatInterval.hourly,
      _details('salawat', 'الصلاة على النبي'),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}
