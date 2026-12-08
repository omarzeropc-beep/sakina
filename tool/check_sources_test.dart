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
      // التدبر لا يغطي كل آية.
      if (res.statusCode != 200 && source != TafsirSource.tadabbur) {
        failed = true;
      }
    }
  }
  for (final (folder, _) in ayahReciters) {
    final audio = await http.head(Uri.parse(ayahAudioUrl(folder, 2, 255)));
    print('audio $folder HTTP ${audio.statusCode}');
    if (audio.statusCode != 200) failed = true;
  }
  var covered = 0;
  for (var a = 1; a <= 30; a++) {
    final res = await http.get(tafsirUri(TafsirSource.tadabbur, 2, a));
    if (res.statusCode == 200 &&
        parseTafsir(TafsirSource.tadabbur, utf8.decode(res.bodyBytes))
            .isNotEmpty) covered++;
  }
  print('tadabbur coverage 2:1-30 HTTP $covered of 30');
  expect(failed, isFalse);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
