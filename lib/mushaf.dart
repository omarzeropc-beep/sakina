import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';

const _pageKey = 'mushaf_page';
const _wirdKey = 'mushaf_wird';

class MushafPage extends StatefulWidget {
  const MushafPage({super.key});

  @override
  State<MushafPage> createState() => _MushafPageState();
}

class _MushafPageState extends State<MushafPage> {
  PageController? _controller;
  late SharedPreferences _prefs;
  int _page = 1;
  bool _bars = true;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        _prefs = p;
        _page = p.getInt(_pageKey) ?? 1;
        _controller = PageController(initialPage: _page - 1);
      });
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _go(int page) => _controller!.jumpToPage(page - 1);

  Future<void> _index() async {
    final page = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.8,
        child: ListView.builder(
          itemCount: 114,
          itemBuilder: (context, i) => ListTile(
            leading: CircleAvatar(child: Text('${i + 1}')),
            title: Text('سورة ${quran.getSurahNameArabic(i + 1)}'),
            trailing: Text('ص ${quran.getPageNumber(i + 1, 1)}'),
            onTap: () =>
                Navigator.pop(context, quran.getPageNumber(i + 1, 1)),
          ),
        ),
      ),
    );
    if (page != null) _go(page);
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null) return const Scaffold();
    final wird = _prefs.getInt(_wirdKey);
    return Scaffold(
      appBar: _bars
          ? AppBar(title: const Text('المصحف الشريف'), actions: [
              IconButton(
                  tooltip: 'الفهرس',
                  icon: const Icon(Icons.list),
                  onPressed: _index),
              IconButton(
                tooltip: 'حفظ وردي هنا',
                icon: Icon(
                    wird == _page ? Icons.bookmark : Icons.bookmark_border),
                onPressed: () =>
                    _prefs.setInt(_wirdKey, _page).then((_) => setState(() {})),
              ),
              IconButton(
                tooltip: 'الذهاب إلى وردي',
                icon: const Icon(Icons.auto_stories),
                onPressed: wird == null ? null : () => _go(wird),
              ),
            ])
          : null,
      body: SafeArea(
        child: GestureDetector(
          onTap: () => setState(() => _bars = !_bars),
          // سياق التطبيق RTL، فتقليب الصفحات يكون كالمصحف.
          child: PageView.builder(
            controller: _controller,
            itemCount: quran.totalPagesCount,
            onPageChanged: (i) {
              setState(() => _page = i + 1);
              _prefs.setInt(_pageKey, _page);
            },
            itemBuilder: (_, i) => _QuranPage(i + 1),
          ),
        ),
      ),
      bottomNavigationBar: _bars
          ? SafeArea(
              child: Row(children: [
                Expanded(
                  child: Slider(
                    min: 1,
                    max: 604,
                    value: _page.toDouble(),
                    label: '$_page',
                    onChanged: (v) => _go(v.round()),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text('$_page'),
                ),
              ]),
            )
          : null,
    );
  }
}

class _QuranPage extends StatelessWidget {
  const _QuranPage(this.page);
  final int page;

  @override
  Widget build(BuildContext context) {
    final data = quran.getPageData(page);
    final first = data.first;
    final scheme = Theme.of(context).colorScheme;
    const style =
        TextStyle(fontFamily: 'AmiriQuran', fontSize: 23, height: 2.1);

    Widget frame(String text) => Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
          decoration: BoxDecoration(
            color: scheme.secondaryContainer,
            border: Border.all(color: scheme.outline, width: 2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(text, textAlign: TextAlign.center, style: style),
        );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('الجزء '
                '${quran.getJuzNumber(first['surah'], first['start'])}'),
            Text('سورة ${quran.getSurahNameArabic(first['surah'])}'),
          ],
        ),
        for (final part in data) ...[
          if (part['start'] == 1) ...[
            frame('سورة ${quran.getSurahNameArabic(part['surah'])}'),
            if (part['surah'] != 1 && part['surah'] != 9)
              const Text(quran.basmala, style: style),
          ],
          Text(
            [
              for (var v = part['start'] as int; v <= part['end']; v++)
                '${quran.getVerse(part['surah'], v)} '
                    '${quran.getVerseEndSymbol(v)}',
            ].join(' '),
            textAlign: TextAlign.justify,
            style: style,
          ),
        ],
      ]),
    );
  }
}
