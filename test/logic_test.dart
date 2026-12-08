import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/history.dart';
import 'package:sakina/mushaf_data.dart';
import 'package:sakina/quran_search.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('الختمة تنتهي بعدد الأيام المختار', () {
    for (final days in [7, 10, 15, 20, 30, 60, 120, 240]) {
      var k = Khatma(days: days, next: 1, start: DateTime(2026, 1, 1));
      var count = 0;
      while (!k.complete) {
        k = k.markDone(DateTime(2026, 1, 1 + count));
        count++;
      }
      expect(count, lessThanOrEqualTo(days));
    }
  });

  test('حساب التأخير', () {
    final k = Khatma(days: 30, next: 1, start: DateTime(2026, 1, 1));
    expect(k.late(DateTime(2026, 1, 1)), 0);
    expect(k.late(DateTime(2026, 1, 4)), 3);
    final done = k.markDone(DateTime(2026, 1, 1));
    expect(done.late(DateTime(2026, 1, 1)), 0);
    expect(done.late(DateTime(2026, 1, 2)), 0);
  });

  test('علامة الإصدار السابق تنتقل للحفظ', () async {
    SharedPreferences.setMockInitialValues({'mushaf_wird': 50});
    final p = await SharedPreferences.getInstance();
    expect(markPage(p, MarkType.memorize), 50);
    await setMark(p, MarkType.memorize, null);
    expect(markPage(p, MarkType.memorize), isNull);
  });

  test('البحث بالكتابة العادية يجد الرسم العثماني', () {
    expect(searchQuran('الصلاة'), contains((2, 3)));
    expect(searchQuran('العالمين'), contains((1, 2)));
    expect(searchQuran('الرحمن الرحيم'), contains((1, 3)));
    expect(searchQuran('الكتاب'), contains((2, 2)));
    expect(searchQuran('الزكاة'), contains((2, 43)));
    expect(searchQuran('قل هو الله أحد'), [(112, 1)]);
  });

  test('أحداث اليوم ثم الشهر', () {
    expect(eventsFor(9, 17).$1, isTrue);
    expect(eventsFor(9, 2).$1, isFalse);
  });
}
