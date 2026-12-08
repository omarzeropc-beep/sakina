import 'dart:math' as math;

import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class City {
  const City(this.name, this.lat, this.lng, this.method,
      [this.madhab = Madhab.shafi]);
  final String name;
  final double lat;
  final double lng;
  final CalculationMethod method;
  final Madhab madhab;
}

// المواعيد تظهر بتوقيت الجهاز.
const cities = <City>[
  City('القاهرة', 30.0444, 31.2357, CalculationMethod.egyptian),
  City('الإسكندرية', 31.2001, 29.9187, CalculationMethod.egyptian),
  City('الجيزة', 30.0131, 31.2089, CalculationMethod.egyptian),
  City('المنصورة', 31.0409, 31.3785, CalculationMethod.egyptian),
  City('طنطا', 30.7865, 31.0004, CalculationMethod.egyptian),
  City('الزقازيق', 30.5877, 31.5020, CalculationMethod.egyptian),
  City('دمنهور', 31.0364, 30.4694, CalculationMethod.egyptian),
  City('بورسعيد', 31.2653, 32.3019, CalculationMethod.egyptian),
  City('الإسماعيلية', 30.5965, 32.2715, CalculationMethod.egyptian),
  City('السويس', 29.9668, 32.5498, CalculationMethod.egyptian),
  City('الفيوم', 29.3084, 30.8428, CalculationMethod.egyptian),
  City('بني سويف', 29.0661, 31.0994, CalculationMethod.egyptian),
  City('المنيا', 28.1099, 30.7503, CalculationMethod.egyptian),
  City('أسيوط', 27.1809, 31.1837, CalculationMethod.egyptian),
  City('سوهاج', 26.5591, 31.6957, CalculationMethod.egyptian),
  City('قنا', 26.1551, 32.7160, CalculationMethod.egyptian),
  City('الأقصر', 25.6872, 32.6396, CalculationMethod.egyptian),
  City('أسوان', 24.0889, 32.8998, CalculationMethod.egyptian),
  City('الغردقة', 27.2579, 33.8116, CalculationMethod.egyptian),
  City('مرسى مطروح', 31.3543, 27.2373, CalculationMethod.egyptian),
  City('العريش', 31.1316, 33.8032, CalculationMethod.egyptian),
  City('الخرطوم', 15.5007, 32.5599, CalculationMethod.egyptian),
  City('طرابلس', 32.8872, 13.1913, CalculationMethod.egyptian),
  City('بنغازي', 32.1167, 20.0667, CalculationMethod.egyptian),
  City('دمشق', 33.5138, 36.2765, CalculationMethod.egyptian),
  City('حلب', 36.2021, 37.1343, CalculationMethod.egyptian),
  City('بيروت', 33.8938, 35.5018, CalculationMethod.egyptian),
  City('مكة المكرمة', 21.3891, 39.8579, CalculationMethod.umm_al_qura),
  City('المدينة المنورة', 24.5247, 39.5692, CalculationMethod.umm_al_qura),
  City('الرياض', 24.7136, 46.6753, CalculationMethod.umm_al_qura),
  City('جدة', 21.4858, 39.1925, CalculationMethod.umm_al_qura),
  City('الدمام', 26.4207, 50.0888, CalculationMethod.umm_al_qura),
  City('الطائف', 21.2703, 40.4158, CalculationMethod.umm_al_qura),
  City('تبوك', 28.3838, 36.5550, CalculationMethod.umm_al_qura),
  City('أبها', 18.2164, 42.5053, CalculationMethod.umm_al_qura),
  City('صنعاء', 15.3694, 44.1910, CalculationMethod.umm_al_qura),
  City('عدن', 12.7855, 45.0187, CalculationMethod.umm_al_qura),
  City('المنامة', 26.2285, 50.5860, CalculationMethod.umm_al_qura),
  City('مسقط', 23.5880, 58.3829, CalculationMethod.umm_al_qura),
  City('أبوظبي', 24.4539, 54.3773, CalculationMethod.dubai),
  City('دبي', 25.2048, 55.2708, CalculationMethod.dubai),
  City('الشارقة', 25.3463, 55.4209, CalculationMethod.dubai),
  City('الكويت', 29.3759, 47.9774, CalculationMethod.kuwait),
  City('الدوحة', 25.2854, 51.5310, CalculationMethod.qatar),
  City('القدس', 31.7683, 35.2137, CalculationMethod.muslim_world_league),
  City('غزة', 31.5017, 34.4668, CalculationMethod.muslim_world_league),
  City('عمّان', 31.9539, 35.9106, CalculationMethod.muslim_world_league),
  City('بغداد', 33.3152, 44.3661, CalculationMethod.muslim_world_league),
  City('البصرة', 30.5085, 47.7804, CalculationMethod.muslim_world_league),
  City('الموصل', 36.3450, 43.1450, CalculationMethod.muslim_world_league),
  City('تونس', 36.8065, 10.1815, CalculationMethod.muslim_world_league),
  City('الجزائر', 36.7538, 3.0588, CalculationMethod.muslim_world_league),
  City('وهران', 35.6971, -0.6308, CalculationMethod.muslim_world_league),
  City('الرباط', 34.0209, -6.8416, CalculationMethod.muslim_world_league),
  City('الدار البيضاء', 33.5731, -7.5898, CalculationMethod.muslim_world_league),
  City('نواكشوط', 18.0735, -15.9582, CalculationMethod.muslim_world_league),
  City('مقديشو', 2.0469, 45.3182, CalculationMethod.muslim_world_league),
  City('جيبوتي', 11.5721, 43.1456, CalculationMethod.muslim_world_league),
  City('موروني', -11.7172, 43.2473, CalculationMethod.muslim_world_league),
  City('أنقرة', 39.9334, 32.8597, CalculationMethod.muslim_world_league),
  City('إسطنبول', 41.0082, 28.9784, CalculationMethod.muslim_world_league),
  City('طهران', 35.6892, 51.3890, CalculationMethod.muslim_world_league),
  City('لندن', 51.5074, -0.1278, CalculationMethod.muslim_world_league),
  City('باريس', 48.8566, 2.3522, CalculationMethod.muslim_world_league),
  City('برلين', 52.5200, 13.4050, CalculationMethod.muslim_world_league),
  City('مدريد', 40.4168, -3.7038, CalculationMethod.muslim_world_league),
  City('روما', 41.9028, 12.4964, CalculationMethod.muslim_world_league),
  City('أمستردام', 52.3676, 4.9041, CalculationMethod.muslim_world_league),
  City('بروكسل', 50.8503, 4.3517, CalculationMethod.muslim_world_league),
  City('فيينا', 48.2082, 16.3738, CalculationMethod.muslim_world_league),
  City('ستوكهولم', 59.3293, 18.0686, CalculationMethod.muslim_world_league),
  City('أثينا', 37.9838, 23.7275, CalculationMethod.muslim_world_league),
  City('موسكو', 55.7558, 37.6173, CalculationMethod.muslim_world_league),
  City('بكين', 39.9042, 116.4074, CalculationMethod.muslim_world_league),
  City('طوكيو', 35.6762, 139.6503, CalculationMethod.muslim_world_league),
  City('سيول', 37.5665, 126.9780, CalculationMethod.muslim_world_league),
  City('بانكوك', 13.7563, 100.5018, CalculationMethod.muslim_world_league),
  City('أبوجا', 9.0765, 7.3986, CalculationMethod.muslim_world_league),
  City('داكار', 14.7167, -17.4677, CalculationMethod.muslim_world_league),
  City('أديس أبابا', 8.9806, 38.7578, CalculationMethod.muslim_world_league),
  City('نيروبي', -1.2921, 36.8219, CalculationMethod.muslim_world_league),
  City('بريتوريا', -25.7479, 28.2293, CalculationMethod.muslim_world_league),
  City('كانبرا', -35.2809, 149.1300, CalculationMethod.muslim_world_league),
  City('برازيليا', -15.7939, -47.8828, CalculationMethod.muslim_world_league),
  City('بوينس آيرس', -34.6037, -58.3816, CalculationMethod.muslim_world_league),
  City('مكسيكو سيتي', 19.4326, -99.1332, CalculationMethod.muslim_world_league),
  City('إسلام آباد', 33.6844, 73.0479, CalculationMethod.karachi),
  City('كراتشي', 24.8607, 67.0011, CalculationMethod.karachi),
  City('كابل', 34.5553, 69.2075, CalculationMethod.karachi),
  City('دكا', 23.8103, 90.4125, CalculationMethod.karachi),
  City('نيودلهي', 28.6139, 77.2090, CalculationMethod.karachi),
  City('كوالالمبور', 3.1390, 101.6869, CalculationMethod.singapore),
  City('جاكرتا', -6.2088, 106.8456, CalculationMethod.singapore),
  City('سنغافورة', 1.3521, 103.8198, CalculationMethod.singapore),
  City('واشنطن', 38.9072, -77.0369, CalculationMethod.north_america),
  City('نيويورك', 40.7128, -74.0060, CalculationMethod.north_america),
  City('أوتاوا', 45.4215, -75.6972, CalculationMethod.north_america),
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
  Color(0xFF2E7D32),
  Color(0xFF00838F),
  Color(0xFF0277BD),
  Color(0xFF4527A0),
  Color(0xFFAD1457),
  Color(0xFFC62828),
  Color(0xFFD84315),
  Color(0xFF5D4037),
  Color(0xFF37474F),
  Color(0xFF827717),
  Color(0xFF1B1B1B),
  Color(0xFF7B5E00),
  Color(0xFF006064),
  Color(0xFF880E4F),
  Color(0xFF33691E),
];

class AppSettings extends ChangeNotifier {
  AppSettings(this._prefs);
  final SharedPreferences _prefs;

  City get city {
    final base = usingGps ? _gpsCity() : listCity;
    return City(base.name, base.lat, base.lng, method ?? base.method,
        hanafiAsr ? Madhab.hanafi : Madhab.shafi);
  }

  City get listCity => cities.firstWhere(
        (c) => c.name == _prefs.getString('city'),
        orElse: () => cities.first,
      );

  bool get usingGps => _prefs.getBool('gps') ?? false;

  // اسم أقرب مدينة وطريقة حسابها.
  City _gpsCity() {
    final lat = _prefs.getDouble('lat') ?? cities.first.lat;
    final lng = _prefs.getDouble('lng') ?? cities.first.lng;
    double distance(City c) {
      final x = (c.lng - lng) * math.cos(lat * math.pi / 180);
      final y = c.lat - lat;
      return x * x + y * y;
    }

    final near = cities.reduce((a, b) => distance(a) <= distance(b) ? a : b);
    return City('موقعي - ${near.name}', lat, lng, near.method);
  }

  Future<void> setLocation(double lat, double lng) async {
    await _prefs.setDouble('lat', lat);
    await _prefs.setDouble('lng', lng);
    await _prefs.setBool('gps', true);
    notifyListeners();
  }

  /// null تعني تلقائياً حسب المدينة.
  CalculationMethod? get method {
    final name = _prefs.getString('method');
    for (final m in CalculationMethod.values) {
      if (m.name == name) return m;
    }
    return null;
  }

  bool get hanafiAsr => _prefs.getBool('hanafi') ?? false;

  Future<void> setMethod(CalculationMethod? value) async {
    if (value == null) {
      await _prefs.remove('method');
    } else {
      await _prefs.setString('method', value.name);
    }
    notifyListeners();
  }

  /// عرض المواقيت: أفقي (الأفق) أو رأسي (المئذنة).
  bool get horizontalTimes => _prefs.getBool('horizontalTimes') ?? false;

  bool get salawatInSilent => _prefs.getBool('salawatSilent') ?? false;

  bool get vibration => _prefs.getBool('vibration') ?? true;

  bool get morningAdhkar => _prefs.getBool('morning') ?? false;
  bool get eveningAdhkar => _prefs.getBool('evening') ?? false;
  int get morningTime => _prefs.getInt('morningTime') ?? 6 * 60;
  int get eveningTime => _prefs.getInt('eveningTime') ?? 17 * 60;

  Future<void> saveAdhkarReminders({
    required bool morning,
    required bool evening,
    required int morningAt,
    required int eveningAt,
  }) async {
    await _prefs.setBool('morning', morning);
    await _prefs.setBool('evening', evening);
    await _prefs.setInt('morningTime', morningAt);
    await _prefs.setInt('eveningTime', eveningAt);
    notifyListeners();
  }

  ThemeMode get themeMode => _prefs.getInt('mode') == ThemeMode.dark.index
      ? ThemeMode.dark
      : ThemeMode.light;

  Color get color => themeColors[_prefs.getInt('color') ?? 0];

  int get colorIndex => _prefs.getInt('color') ?? 0;

  bool get adhanAlerts => _prefs.getBool('adhan') ?? true;
  bool get adhanScreen => _prefs.getBool('adhanScreen') ?? true;

  // الإقامة لكل صلاة: 0 الفجر ... 4 العشاء
  bool iqamaEnabled(int i) =>
      _prefs.getBool('iqama_$i') ?? _prefs.getBool('iqama') ?? true;
  int iqamaMinutes(int i) =>
      _prefs.getInt('iqamaMin_$i') ?? _prefs.getInt('iqamaMinutes') ?? 15;

  Future<void> saveIqama(List<bool> enabled, List<int> minutes) async {
    for (var i = 0; i < 5; i++) {
      await _prefs.setBool('iqama_$i', enabled[i]);
      await _prefs.setInt('iqamaMin_$i', minutes[i]);
    }
    notifyListeners();
  }

  bool get salawatAlerts => _prefs.getBool('salawat') ?? false;
  int get salawatCount => _prefs.getInt('salawatCount') ?? 5;
  bool get sleepEnabled => _prefs.getBool('sleep') ?? true;
  // بالدقائق من منتصف الليل
  int get sleepFrom => _prefs.getInt('sleepFrom') ?? 23 * 60;
  int get sleepTo => _prefs.getInt('sleepTo') ?? 8 * 60;
  // 0 صوت وإشعار، 1 صوت فقط، 2 إشعار فقط
  int get salawatMode =>
      _prefs.getInt('salawatMode') ??
      ((_prefs.getBool('salawatSoundOnly') ?? false) ? 1 : 0);

  Future<void> saveSalawat({
    required bool enabled,
    required int count,
    required bool sleep,
    required int from,
    required int to,
    required int mode,
  }) async {
    await _prefs.setBool('salawat', enabled);
    await _prefs.setInt('salawatCount', count);
    await _prefs.setBool('sleep', sleep);
    await _prefs.setInt('sleepFrom', from);
    await _prefs.setInt('sleepTo', to);
    await _prefs.setInt('salawatMode', mode);
    notifyListeners();
  }

  Future<void> saveTheme(ThemeMode mode, int colorIndex) async {
    await _prefs.setInt('mode', mode.index);
    await _prefs.setInt('color', colorIndex);
    notifyListeners();
  }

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

  String get scheduleSignature => [
        muezzin, fajrMuezzin, city.name, city.lat, city.lng,
        city.method.name, hanafiAsr, adhanAlerts, adhanScreen, vibration,
        morningAdhkar, eveningAdhkar, morningTime, eveningTime,
        for (var i = 0; i < 5; i++) '${iqamaEnabled(i)}${iqamaMinutes(i)}',
        salawatAlerts, salawatCount, sleepEnabled, sleepFrom, sleepTo,
        salawatMode, salawatInSilent,
      ].join(' ');

  Future<void> setFlag(String key, bool value) async {
    await _prefs.setBool(key, value);
    notifyListeners();
  }

  Future<void> setCity(String name) async {
    await _prefs.setString('city', name);
    await _prefs.setBool('gps', false);
    notifyListeners();
  }
}
