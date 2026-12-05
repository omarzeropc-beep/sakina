import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notifications.dart';
import 'settings.dart';
import 'splash.dart';
import 'widget_data.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.omarhussein.sakina.audio',
    androidNotificationChannelName: 'تشغيل القرآن',
    androidNotificationOngoing: true,
  );
  final settings = AppSettings(await SharedPreferences.getInstance());
  runApp(SakinaApp(settings: settings));

  // بعد ظهور الواجهة حتى لا يتأخر فتح التطبيق.
  var signature = settings.scheduleSignature;
  await initNotifications();
  await reschedule(settings);
  await saveWidgetData(settings);
  await native.invokeMethod('updateWidgets');
  settings.addListener(() async {
    if (settings.scheduleSignature == signature) return;
    signature = settings.scheduleSignature;
    await reschedule(settings);
    await saveWidgetData(settings);
    await native.invokeMethod('updateWidgets');
  });
}

class SakinaApp extends StatelessWidget {
  const SakinaApp({super.key, required this.settings});
  final AppSettings settings;

  ThemeData _theme(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: settings.color,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    final light = brightness == Brightness.light;
    final background = light ? const Color(0xFFF8F5EE) : const Color(0xFF0E1514);
    return ThemeData(
      colorScheme: scheme,
      fontFamily: 'Tajawal',
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        titleTextStyle: TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: light ? Colors.white : const Color(0xFF18211F),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5))),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (_, __) => MaterialApp(
        title: 'سكينة',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        themeMode: settings.themeMode,
        home: SplashScreen(settings: settings),
      ),
    );
  }
}
