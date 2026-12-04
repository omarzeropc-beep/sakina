import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';

const _pageKey = 'mushaf_page';
const _wirdKey = 'mushaf_wird';

class MushafPage extends StatefulWidget {
  const MushafPage({super.key});

  @override
  State<MushafPage> createState() => _MushafPageState();
}

/// فهرس السور.
class _MushafPageState extends State<MushafPage> {
  SharedPreferences? _prefs;
  String _query = '';

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _prefs = p);
    });
  }

  Future<void> _open(int page) async {
    // التنقل الرئيسي حتى يختفي الشريط السفلي أثناء القراءة.
    await Navigator.of(context, rootNavigator: true)
        .push(MaterialPageRoute<void>(builder: (_) => _Reader(page)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final last = _prefs?.getInt(_pageKey);
    final wird = _prefs?.getInt(_wirdKey);
    final surahs = [
      for (var s = 1; s <= 114; s++)
        if (quran.getSurahNameArabic(s).contains(_query)) s,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('المصحف الشريف')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            if (last != null)
              Expanded(
                child: FilledButton.tonalIcon(
                  icon: const Icon(Icons.history),
                  label: Text('آخر قراءة ($last)'),
                  onPressed: () => _open(last),
                ),
              ),
            if (last != null && wird != null) const SizedBox(width: 8),
            if (wird != null)
              Expanded(
                child: FilledButton.icon(
                  icon: const Icon(Icons.bookmark),
                  label: Text('وردي ($wird)'),
                  onPressed: () => _open(wird),
                ),
              ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search), hintText: 'ابحث عن سورة'),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: surahs.length,
            itemBuilder: (context, i) {
              final s = surahs[i];
              return ListTile(
                leading: CircleAvatar(child: Text('$s')),
                title: Text('سورة ${quran.getSurahNameArabic(s)}',
                    style: const TextStyle(
                        fontFamily: 'AmiriQuran', fontSize: 20)),
                trailing: Text('ص ${quran.getPageNumber(s, 1)}'),
                onTap: () => _open(quran.getPageNumber(s, 1)),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _Reader extends StatefulWidget {
  const _Reader(this.initialPage);
  final int initialPage;

  @override
  State<_Reader> createState() => _ReaderState();
}

class _ReaderState extends State<_Reader> {
  late final _controller = PageController(initialPage: widget.initialPage - 1);
  late int _page = widget.initialPage;
  SharedPreferences? _prefs;
  bool _bars = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SharedPreferences.getInstance().then((p) {
      p.setInt(_pageKey, _page);
      if (mounted) setState(() => _prefs = p);
    });
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wird = _prefs?.getInt(_wirdKey);
    return Scaffold(
      appBar: _bars
          ? AppBar(title: const Text('المصحف الشريف'), actions: [
              IconButton(
                tooltip: 'حفظ وردي هنا',
                icon: Icon(
                    wird == _page ? Icons.bookmark : Icons.bookmark_border),
                onPressed: () async {
                  await _prefs?.setInt(_wirdKey, _page);
                  if (mounted) setState(() {});
                },
              ),
            ])
          : null,
      body: SafeArea(
        child: GestureDetector(
          // لمسة تُظهر الأدوات أو تخفيها.
          onTap: () => setState(() => _bars = !_bars),
          // سياق التطبيق RTL، فتقليب الصفحات يكون كالمصحف.
          child: PageView.builder(
            controller: _controller,
            itemCount: quran.totalPagesCount,
            onPageChanged: (i) {
              setState(() => _page = i + 1);
              _prefs?.setInt(_pageKey, _page);
            },
            itemBuilder: (_, i) => _QuranPage(i + 1),
          ),
        ),
      ),
      bottomNavigationBar: _bars
          ? SafeArea(
              child: SizedBox(
                height: 56,
                child: Row(children: [
                Expanded(
                  child: Slider(
                    min: 1,
                    max: 604,
                    value: _page.toDouble(),
                    label: '$_page',
                    onChanged: (v) => _controller.jumpToPage(v.round() - 1),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text('$_page'),
                ),
                ]),
              ),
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
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text('$page'),
        ),
      ]),
    );
  }
}
