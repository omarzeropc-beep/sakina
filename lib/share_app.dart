import 'dart:io';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'notifications.dart';

const appVersion = '1.1';

const _message = 'تطبيق سكينة 🌿 مواقيت الصلاة والأذان والأذكار والمصحف.\n'
    'صدقة جارية، شاركه لتكسب الأجر.';

/// المثبّت من ملف APK يُرسل الملف نفسه، ومن المتجر يُرسل الرابط.
Future<void> shareApp(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final path = await native.invokeMethod<String>('apkPath') ?? '';
    if (path.isEmpty) {
      await SharePlus.instance.share(ShareParams(
          text: '$_message\n'
              'https://play.google.com/store/apps/details?id=com.omarhussein.sakina'));
      return;
    }
    final copy =
        await File(path).copy('${Directory.systemTemp.path}/Sakina.apk');
    await SharePlus.instance.share(ShareParams(
      text: _message,
      files: [
        XFile(copy.path, mimeType: 'application/vnd.android.package-archive')
      ],
    ));
  } catch (_) {
    messenger.showSnackBar(const SnackBar(content: Text('تعذرت المشاركة')));
  }
}

class ShareAppCard extends StatelessWidget {
  const ShareAppCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFE8C77A), width: 2),
        gradient: const LinearGradient(
            colors: [Color(0xFF12604F), Color(0xFF041A1C)]),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: () => shareApp(context),
          child: const Padding(
            padding: EdgeInsets.all(18),
            child: Row(children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: Color(0xFFE8C77A),
                child: Icon(Icons.share_rounded, color: Color(0xFF041A1C)),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('شارك التطبيق',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.bold)),
                    Text('الدال على الخير كفاعله',
                        style: TextStyle(color: Color(0xFFE8C77A))),
                  ],
                ),
              ),
              Icon(Icons.chevron_left, color: Colors.white70),
            ]),
          ),
        ),
      ),
    );
  }
}
