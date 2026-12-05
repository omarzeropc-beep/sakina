import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class City {
  const City(this.name, this.lat, this.lng, this.method);
  final String name;
  final double lat;
  final double lng;
  final CalculationMethod method;
}

// المواعيد تظهر بتوقيت الجهاز.
const cities = <City>[
  City('القاهرة', 30.0444, 31.2357, CalculationMethod.egyptian),
  City('الإسكندرية', 31.2001, 29.9187, CalculationMethod.egyptian),
  City('المنصورة', 31.0409, 31.3785, CalculationMethod.egyptian),
  City('طنطا', 30.7865, 31.0004, CalculationMethod.egyptian),
  City('أسيوط', 27.1809, 31.1837, CalculationMethod.egyptian),
  City('أسوان', 24.0889, 32.8998, CalculationMethod.egyptian),
  City('مكة المكرمة', 21.3891, 39.8579, CalculationMethod.umm_al_qura),
  City('المدينة المنورة', 24.5247, 39.5692, CalculationMethod.umm_al_qura),
  City('الرياض', 24.7136, 46.6753, CalculationMethod.umm_al_qura),
];

const themeColors = <Color>[
  Color(0xFF0E5C4C),
  Color(0xFF1D4E89),
  Color(0xFF6B3FA0),
  Color(0xFF8A5A2B),
  Color(0xFF9B2C4B),
  Color(0xFF00695C),
  Color(0xFF283593),
  Color(0xFF455A64),
  Color(0xFFB26A00),
];

class AppSettings extends ChangeNotifier {
  AppSettings(this._prefs);
  final SharedPreferences _prefs;

  City get city => cities.firstWhere(
        (c) => c.name == _prefs.getString('city'),
        orElse: () => cities.first,
      );

  ThemeMode get themeMode => _prefs.getInt('mode') == ThemeMode.dark.index
      ? ThemeMode.dark
      : ThemeMode.light;

  Color get color => themeColors[_prefs.getInt('color') ?? 0];

  bool get adhanAlerts => _prefs.getBool('adhan') ?? true;
  bool get iqamaAlerts => _prefs.getBool('iqama') ?? true;
  bool get salawatAlerts => _prefs.getBool('salawat') ?? false;
  int get iqamaMinutes => _prefs.getInt('iqamaMinutes') ?? 15;

  String get muezzin => _prefs.getString('muezzin') ?? 'adhan_khalaf_1';
  String get fajrMuezzin =>
      _prefs.getString('fajrMuezzin') ?? 'fajr_khalaf_fajr';

  Future<void> setFajrMuezzin(String value) async {
    await _prefs.setString('fajrMuezzin', value);
    notifyListeners();
  }

  Future<void> setMuezzin(String value) async {
    await _prefs.setString('muezzin', value);
    notifyListeners();
  }

  String get scheduleSignature =>
      '$muezzin $fajrMuezzin ${city.name} $adhanAlerts $iqamaAlerts $salawatAlerts $iqamaMinutes';

  Future<void> setFlag(String key, bool value) async {
    await _prefs.setBool(key, value);
    notifyListeners();
  }

  Future<void> setIqamaMinutes(int value) async {
    await _prefs.setInt('iqamaMinutes', value);
    notifyListeners();
  }

  Future<void> setCity(String name) async {
    await _prefs.setString('city', name);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _prefs.setInt('mode', mode.index);
    notifyListeners();
  }

  Future<void> setColor(int index) async {
    await _prefs.setInt('color', index);
    notifyListeners();
  }
}
