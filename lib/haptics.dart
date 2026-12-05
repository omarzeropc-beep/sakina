import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> haptic({bool strong = false}) async {
  final prefs = await SharedPreferences.getInstance();
  if (!(prefs.getBool('vibration') ?? true)) return;
  await (strong ? HapticFeedback.vibrate() : HapticFeedback.lightImpact());
}
