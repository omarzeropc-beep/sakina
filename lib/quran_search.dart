// البحث بالكلمة في القرآن كله.
import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

import 'mushaf_data.dart';

List<(int, int, String)>? _index;

/// يرجع (السورة، الآية) لكل آية تحتوي على العبارة.
List<(int, int)> searchQuran(String query) {
  final q = normalizeArabic(query);
  if (q.length < 2) return const [];
  _index ??= [
    for (var s = 1; s <= 114; s++)
      for (var a = 1; a <= quran.getVerseCount(s); a++)
        (s, a, normalizeArabic(quran.getVerse(s, a))),
  ];
  return [
    for (final (s, a, text) in _index!)
      if (text.contains(q)) (s, a),
  ];
}

class QuranSearchPage extends StatefulWidget {
  const QuranSearchPage({super.key, required this.onOpen});
  final Future<void> Function(int surah, int ayah) onOpen;

  @override
  State<QuranSearchPage> createState() => _QuranSearchPageState();
}

class _QuranSearchPageState extends State<QuranSearchPage> {
  List<(int, int)> _results = const [];
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('البحث في القرآن')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'اكتب كلمة أو جزءاً من آية'),
            onChanged: (v) => setState(() {
              _query = v;
              _results = searchQuran(v);
            }),
          ),
        ),
        if (_query.length > 1)
          Text('${_results.length} نتيجة',
              style: TextStyle(color: scheme.primary)),
        Expanded(
          child: ListView.separated(
            itemCount: _results.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final (s, a) = _results[i];
              return ListTile(
                title: Text(quran.getVerse(s, a),
                    style: const TextStyle(
                        fontFamily: 'AmiriQuran', fontSize: 19, height: 2)),
                subtitle: Text('سورة ${quran.getSurahNameArabic(s)} • آية $a'
                    ' • ص ${quran.getPageNumber(s, a)}'),
                onTap: () => widget.onOpen(s, a),
              );
            },
          ),
        ),
      ]),
    );
  }
}
