// يتأكد أن روابط التفسير وصوت الآيات تعمل.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sakina/mushaf_data.dart';

void main() {
  test('sources', () async {
  var failed = false;
  for (final source in TafsirSource.values) {
    for (final (s, a) in [(1, 1), (2, 255), (114, 6)]) {
      final res = await http.get(tafsirUri(source, s, a));
      var text = '';
      if (res.statusCode == 200) {
        text = parseTafsir(source, utf8.decode(res.bodyBytes));
      }
      print('${source.name} $s:$a HTTP ${res.statusCode} ${text.length} '
          '${text.substring(0, text.length.clamp(0, 70))}');
      if (res.statusCode != 200) failed = true;
    }
  }
  final audio = await http.head(Uri.parse(ayahAudioUrl(2, 255)));
  print('audio HTTP ${audio.statusCode}');
  if (audio.statusCode != 200) failed = true;
  expect(failed, isFalse);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
