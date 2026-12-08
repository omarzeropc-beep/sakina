// بيانات المصحف: العلامات والورد والتفسير.
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const totalPages = 604;

enum MarkType { reading, memorize, review, tadabbur }

const markNames = {
  MarkType.reading: 'قراءة',
  MarkType.memorize: 'حفظ',
  MarkType.review: 'مراجعة',
  MarkType.tadabbur: 'تدبر',
};

/// علامة لكل نوع، تحفظ رقم الصفحة.
int? markPage(SharedPreferences p, MarkType type) =>
    p.getInt('mark_${type.name}') ??
    // علامة الإصدار 1.0 كانت علامة الحفظ.
    (type == MarkType.memorize ? p.getInt('mushaf_wird') : null);

Future<void> setMark(SharedPreferences p, MarkType type, int? page) async {
  if (type == MarkType.memorize) await p.remove('mushaf_wird');
  if (page == null) {
    await p.remove('mark_${type.name}');
  } else {
    await p.setInt('mark_${type.name}', page);
  }
}

String _day(DateTime d) => '${d.year}-${d.month}-${d.day}';

/// خطة الختمة: عدد أيام، وصفحة البداية لورد اليوم.
class Khatma {
  const Khatma({
    required this.days,
    required this.next,
    required this.start,
    this.lastDone = '',
    this.finished = 0,
  });

  final int days;
  final int next;
  final DateTime start;
  final String lastDone;
  final int finished;

  int get perDay => (totalPages / days).ceil();
  bool get complete => next > totalPages;
  int get from => complete ? totalPages : next;
  int get to => (from + perDay - 1).clamp(1, totalPages);
  double get progress => ((next - 1) / totalPages).clamp(0.0, 1.0);
  int get remainingDays => ((totalPages - next + 1) / perDay).ceil();
  bool doneToday(DateTime now) => lastDone == _day(now);

  /// عدد الأوراد المتأخرة عن الخطة (اليوم الحالي لا يحسب).
  int late(DateTime now) {
    final passed = DateTime.utc(now.year, now.month, now.day)
        .difference(DateTime.utc(start.year, start.month, start.day))
        .inDays;
    final value = passed - finished - (doneToday(now) ? -1 : 0);
    return complete || value < 0 ? 0 : value;
  }

  Khatma markDone(DateTime now) => Khatma(
        days: days,
        next: to + 1,
        start: start,
        lastDone: _day(now),
        finished: finished + 1,
      );

  Map<String, Object> toJson() => {
        'days': days,
        'next': next,
        'start': start.toIso8601String(),
        'lastDone': lastDone,
        'finished': finished,
      };

  static Khatma? load(SharedPreferences p) {
    final raw = p.getString('khatma');
    if (raw == null) return null;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return Khatma(
      days: j['days'] as int,
      next: j['next'] as int,
      start: DateTime.parse(j['start'] as String),
      lastDone: j['lastDone'] as String,
      finished: j['finished'] as int,
    );
  }

  Future<void> save(SharedPreferences p) =>
      p.setString('khatma', jsonEncode(toJson()));
}

enum TafsirSource { muyassar, ibnKathir, saadi, words, tadabbur }

const tafsirNames = {
  TafsirSource.muyassar: 'الميسر',
  TafsirSource.ibnKathir: 'ابن كثير',
  TafsirSource.saadi: 'السعدي',
  TafsirSource.words: 'معاني الكلمات',
  TafsirSource.tadabbur: 'تدبر وعمل',
};

const _editions = {
  TafsirSource.muyassar: 'ar-tafsir-muyassar',
  TafsirSource.ibnKathir: 'ar-tafsir-ibn-kathir',
  TafsirSource.saadi: 'ar-tafseer-al-saddi',
  TafsirSource.tadabbur: 'tadabbur-wa-amal',
};

Uri tafsirUri(TafsirSource source, int surah, int ayah) => Uri.parse(
    source == TafsirSource.words
        ? 'https://quranenc.com/api/v1/translation/aya/arabic_seraj/$surah/$ayah'
        : 'https://cdn.jsdelivr.net/gh/spa5k/tafsir_api@main/tafsir/'
            '${_editions[source]}/$surah/$ayah.json');

String parseTafsir(TafsirSource source, String body) {
  final j = jsonDecode(body) as Map<String, dynamic>;
  final text = source == TafsirSource.words
      ? (j['result'] as Map<String, dynamic>)['translation']
      : j['text'];
  return (text as String? ?? '').trim();
}

/// يحمل التفسير مرة ثم يقرأه من ذاكرة التطبيق بدون إنترنت.
Future<String> loadTafsir(TafsirSource source, int surah, int ayah) async {
  final file = File(
      '${Directory.systemTemp.path}/tafsir_${source.name}_${surah}_$ayah.json');
  if (await file.exists()) {
    return parseTafsir(source, await file.readAsString());
  }
  final res = await http
      .get(tafsirUri(source, surah, ayah))
      .timeout(const Duration(seconds: 20));
  // بعض الآيات ليس لها مادة في الكتاب.
  if (res.statusCode == 404) return '';
  if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
  final body = utf8.decode(res.bodyBytes);
  final text = parseTafsir(source, body);
  await file.writeAsString(body);
  return text;
}

/// قراء الآيات: (مجلد everyayah، الاسم).
const ayahReciters = <(String, String)>[
  ('Alafasy_128kbps', 'مشاري العفاسي'),
  ('Husary_128kbps', 'محمود خليل الحصري'),
  ('Minshawy_Murattal_128kbps', 'محمد صديق المنشاوي'),
  ('Abdul_Basit_Murattal_192kbps', 'عبد الباسط عبد الصمد'),
  ('Abdurrahmaan_As-Sudais_192kbps', 'عبد الرحمن السديس'),
  ('Saood_ash-Shuraym_128kbps', 'سعود الشريم'),
  ('MaherAlMuaiqly128kbps', 'ماهر المعيقلي'),
  ('Yasser_Ad-Dussary_128kbps', 'ياسر الدوسري'),
  ('Muhammad_Ayyoub_128kbps', 'محمد أيوب'),
  ('Ghamadi_40kbps', 'سعد الغامدي'),
];

String ayahAudioUrl(String folder, int surah, int ayah) =>
    'https://everyayah.com/data/$folder/'
    '${surah.toString().padLeft(3, '0')}${ayah.toString().padLeft(3, '0')}.mp3';

/// يوحد الرسم العثماني وكتابة المستخدم حتى يتطابقا في البحث.
String normalizeArabic(String text) => text
    // واو أو ياء فوقها ألف خنجرية تنطق ألفاً (الصلوٰة).
    .replaceAll(RegExp('\u0648\u0670(?=\u0629)'), 'ا')
    .replaceAll(
        RegExp('[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'),
        '')
    .replaceAll(RegExp('[ءأإآٱاٲٳ]'), '')
    .replaceAll(RegExp('[ىئی]'), 'ي')
    .replaceAll('ؤ', 'و')
    .replaceAll('ة', 'ه')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
