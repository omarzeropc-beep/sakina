// يلتقط صور الشاشات لمراجعة التصميم.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/about_page.dart';
import 'package:sakina/adhkar.dart';
import 'package:sakina/adhkar_home.dart';
import 'package:sakina/calendar.dart';
import 'package:sakina/settings_sections.dart';
import 'package:sakina/main.dart';
import 'package:sakina/mushaf.dart';
import 'package:sakina/settings.dart';
import 'package:sakina/settings_page.dart';
import 'package:sakina/home.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final manifest =
        jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
    for (final family in manifest) {
      final loader = FontLoader(family['family'] as String);
      for (final font in family['fonts'] as List) {
        loader.addFont(rootBundle.load(font['asset'] as String));
      }
      await loader.load();
    }
  });

  Future<void> shot(WidgetTester tester, String name,
      Widget Function(AppSettings) screen) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings(await SharedPreferences.getInstance());
    final app = SakinaApp(settings: settings);
    late ThemeData theme;
    await tester.pumpWidget(app);
    theme = tester.widget<MaterialApp>(find.byType(MaterialApp)).theme!;
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: Directionality(
          textDirection: TextDirection.rtl, child: screen(settings)),
    ));
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        await precacheImage((element.widget as Image).image, element);
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pump(const Duration(seconds: 1));
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('shots/$name.png'));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  testWidgets('home', (t) => shot(t, 'home', (s) => HomePage(settings: s)));
  testWidgets('settings',
      (t) => shot(t, 'settings', (s) => SettingsPage(settings: s)));
  testWidgets('tasbih', (t) => shot(t, 'tasbih', (s) => const TasbihPage()));
  testWidgets(
      'calendar', (t) => shot(t, 'calendar', (s) => const CalendarPage()));
  testWidgets('about', (t) => shot(t, 'about', (s) => const AboutPage()));
  testWidgets('appearance',
      (t) => shot(t, 'appearance', (s) => AppearancePage(settings: s)));
  testWidgets('salawat',
      (t) => shot(t, 'salawat', (s) => SalawatPage(settings: s)));
  for (final page in [604]) {
    testWidgets('mushaf $page',
        (t) => shot(t, 'mushaf_$page', (s) => Scaffold(body: MushafSheet(page))));
  }
  testWidgets(
      'dhikr',
      (t) => shot(
          t,
          'dhikr',
          (s) => const DhikrPage(DhikrCategory(
              1, 'التسبيح', [Dhikr('سبحان الله', 3), Dhikr('الحمد لله', 3)]))));
}
