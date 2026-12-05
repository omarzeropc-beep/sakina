import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'notifications.dart';
import 'settings.dart';

/// يحدد الموقع الحالي ويحفظه.
Future<void> useGps(BuildContext context, AppSettings settings) async {
  final messenger = ScaffoldMessenger.of(context);
  void say(String text) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
  say('جارٍ تحديد موقعك…');
  try {
    final p = await native.invokeMapMethod<String, double>('location');
    await settings.setLocation(p!['lat']!, p['lng']!);
    say('تم تحديد موقعك');
  } on PlatformException catch (e) {
    say(switch (e.code) {
      'denied' => 'يلزم السماح بإذن الموقع',
      'disabled' => 'فعّل خدمة الموقع (GPS) في الموبايل ثم أعد المحاولة',
      _ => 'تعذر تحديد الموقع، حاول مرة أخرى',
    });
  }
}

Future<void> showCityPicker(BuildContext context, AppSettings settings) {
  var query = '';
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (sheet) => StatefulBuilder(
      builder: (sheet, setState) {
        final found = cities.where((c) => c.name.contains(query)).toList();
        return Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
          child: SizedBox(
            height: MediaQuery.sizeOf(sheet).height * 0.7,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48)),
                    icon: const Icon(Icons.my_location),
                    label: const Text('تحديد موقعي بالـ GPS'),
                    onPressed: () {
                      Navigator.pop(sheet);
                      useGps(context, settings);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: 'ابحث عن مدينة'),
                    onChanged: (v) => setState(() => query = v),
                  ),
                ]),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: found.length,
                  itemBuilder: (_, i) => ListTile(
                    title: Text(found[i].name),
                    trailing: !settings.usingGps &&
                            found[i].name == settings.listCity.name
                        ? const Icon(Icons.check_circle)
                        : null,
                    onTap: () {
                      settings.setCity(found[i].name);
                      Navigator.pop(sheet);
                    },
                  ),
                ),
              ),
            ]),
          ),
        );
      },
    ),
  );
}
