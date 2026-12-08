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
import 'package:sakina/muezzin_settings.dart';
import 'package:sakina/mushaf.dart';
import 'package:sakina/settings.dart';
import 'package:sakina/settings_page.dart';
import 'package:sakina/home.dart';
import 'package:sakina/shell.dart';
import 'package:sakina/widgets_page.dart';
import 'package:sakina/whats_new.dart';
import 'package:sakina/quran_search.dart';
import 'package:sakina/wird.dart';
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
      Widget Function(AppSettings) screen,
      {double height = 2340,
      Map<String, Object> prefs = const {},
      Future<void> Function()? act}) async {
    tester.view.physicalSize = Size(1080, height);
    tester.view.devicePixelRatio = 2.75;
    SharedPreferences.setMockInitialValues(prefs);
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
    if (act != null) await act();
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('shots/$name.png'));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  testWidgets('home', (t) => shot(t, 'home', (s) => HomePage(settings: s)));
  testWidgets(
      'home full',
      (t) => shot(t, 'home_full', (s) => HomePage(settings: s), height: 3900));
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
  }

  for (final index in [false, true]) {
    final name = index ? 'reader_index' : 'reader_bars';
    testWidgets(
        name,
        (t) => shot(t, name, (s) => const MushafPage(),
                prefs: {'mushaf_page': 604, 'mark_memorize': 604}, act: () async {
              await t.tap(find.text('آخر قراءة (604)'));
              await settle(t);
              await t.tapAt(const Offset(196, 425));
              await settle(t);
              if (index) {
                await t.tap(find.byTooltip('الفهرس'));
                await settle(t);
              }
            }));
  }
  testWidgets(
      'iqama', (t) => shot(t, 'iqama', (s) => IqamaPage(settings: s)));
  testWidgets(
      'muezzin', (t) => shot(t, 'muezzin', (s) => MuezzinPage(settings: s)));
  testWidgets(
      'shell', (t) => shot(t, 'shell', (s) => Shell(settings: s)));
  testWidgets(
      'home horizontal',
      (t) => shot(t, 'home_horizontal', (s) => HomePage(settings: s),
          prefs: {'horizontalTimes': true}));
  testWidgets(
      'wird new', (t) => shot(t, 'wird_new', (s) => WirdPage(onRead: (_) async {})));
  testWidgets(
      'wird today',
      (t) => shot(t, 'wird_today', (s) => WirdPage(onRead: (_) async {}), prefs: {
            'khatma': '{"days":30,"next":43,"start":"2026-12-05T00:00:00.000",'
                '"lastDone":"","finished":2}'
          }));
  testWidgets('mushaf night', (t) => shot(t, 'mushaf_night',
      (s) => const Scaffold(
          body: MushafSheet(3,
              paper: Color(0xFF0D0F0E), ink: Color(0xFFE6DFCF), selected: (2, 7)))));
  testWidgets('whats new',
      (t) => shot(t, 'whats_new', (s) => const WhatsNewPage(), height: 3900));
  testWidgets('search', (t) => shot(t, 'search', (s) => QuranSearchPage(onOpen: (_, __) async {}), act: () async {
        await t.enterText(find.byType(TextField), 'الصلاة');
        await t.pump(const Duration(seconds: 1));
      }));
  testWidgets('settings full',
      (t) => shot(t, 'settings_full', (s) => SettingsPage(settings: s), height: 3700));
  testWidgets('adhkar home',
      (t) => shot(t, 'adhkar_home', (s) => const AdhkarHome()));
  testWidgets('widgets page',
      (t) => shot(t, 'widgets_page', (s) => const WidgetsPage(), height: 3900));
  testWidgets('calculation',
      (t) => shot(t, 'calculation', (s) => CalculationPage(settings: s), height: 3000));
  testWidgets('reminders',
      (t) => shot(t, 'reminders', (s) => AdhkarReminderPage(settings: s)));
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
