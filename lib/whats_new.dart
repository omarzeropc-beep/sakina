// تعريف بمميزات الإصدار الحالي.
import 'package:flutter/material.dart';

import 'share_app.dart';

const _features = <(IconData, String, List<String>)>[
  (Icons.home_rounded, 'الرئيسية', [
    'كارت الصلاة القادمة أصغر وأوضح',
    'عرضان للمواقيت: المئذنة (رأسي) والأفق (أفقي)',
    'برواز جديد لحديث اليوم',
  ]),
  (Icons.menu_book, 'المصحف', [
    'تقليب أسرع، وتكبير وتصغير الصفحة بإصبعين',
    'وضع ليلي وأربع خلفيات',
    'اضغط مطولاً على أي آية: استماع بعشرة قراء، وتفسير الميسر وابن كثير والسعدي، ومعاني الكلمات، وتدبر وعمل',
    'البحث بالكلمة من أيقونة البحث أعلى المصحف',
    'الورد اليومي وخطة الختمة',
    'أربع علامات: قراءة وحفظ ومراجعة وتدبر',
  ]),
  (Icons.volume_up, 'الصوت', [
    'زر الصوت يرفع ويخفض الإذاعة والتلاوة عادي، ويسكت الأذان فقط',
    'الإذاعة والتلاوة تتوقف مؤقتاً وقت الأذان',
    'الصلاة على النبي بصوت الإشعارات، مع خيار تشغيلها في الصامت',
    'مشغل أصغر',
  ]),
  (Icons.mosque, 'الأذان', ['أربعة أشكال وستة ألوان لشاشة الأذان']),
  (Icons.widgets, 'الودجيت', [
    'تصميم جديد وودجيتان إضافيتان للمواقيت',
    'أرقام 123 أو ١٢٣ حسب اختيارك',
    'معاينة كل ودجيت بشكلها الحقيقي قبل إضافتها',
    'النصوص تكبر وتصغر مع حجم الودجيت',
  ]),
  (Icons.calendar_month, 'التقويم', ['حدث في مثل هذا اليوم']),
];

class WhatsNewPage extends StatelessWidget {
  const WhatsNewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('ما الجديد في $appVersion')),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        for (final (icon, title, lines) in _features)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    CircleAvatar(
                      backgroundColor: scheme.primary,
                      child: Icon(icon, color: scheme.onPrimary),
                    ),
                    const SizedBox(width: 10),
                    Text(title,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                  ]),
                  for (final line in lines)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('• $line'),
                    ),
                ],
              ),
            ),
          ),
      ]),
    );
  }
}
