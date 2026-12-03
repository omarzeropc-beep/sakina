import 'package:hijri/hijri_calendar.dart';

const weekdays = [
  'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'
];
const gregorianMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
];
const hijriMonths = [
  'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى',
  'جمادى الآخرة', 'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة'
];

String hijriText(DateTime d) {
  final h = HijriCalendar.fromDate(d);
  return '${h.hDay} ${hijriMonths[h.hMonth - 1]} ${h.hYear} هـ';
}

String gregorianText(DateTime d) =>
    '${d.day} ${gregorianMonths[d.month - 1]} ${d.year} م';
