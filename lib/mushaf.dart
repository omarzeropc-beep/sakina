import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qcf_quran/qcf_quran.dart' show QcfPage, QcfThemeData;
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

  Future<void> _toggleBookmark() async {
    if (_prefs?.getInt(_wirdKey) == _page) {
      await _prefs?.remove(_wirdKey);
    } else {
      await _prefs?.setInt(_wirdKey, _page);
    }
    if (mounted) setState(() {});
  }

  Future<void> _index() async {
    final wird = _prefs?.getInt(_wirdKey);
    final current = quran.getPageData(_page).first['surah'] as int;
    final page = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        return SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.75,
          child: Column(children: [
            if (wird != null)
              ListTile(
                tileColor: const Color(0xFFB3261E),
                textColor: Colors.white,
                iconColor: Colors.white,
                leading: const Icon(Icons.bookmark_rounded),
                title: const Text('علامة الحفظ'),
                trailing: Text('ص $wird'),
                onTap: () => Navigator.pop(context, wird),
              ),
            Expanded(
              child: ListView.builder(
                itemCount: 114,
                itemBuilder: (context, i) {
                  final start = quran.getPageNumber(i + 1, 1);
                  return ListTile(
                    tileColor: current == i + 1
                        ? scheme.primary.withValues(alpha: 0.16)
                        : null,
                    leading: CircleAvatar(child: Text('${i + 1}')),
                    title: Text('سورة ${quran.getSurahNameArabic(i + 1)}',
                        style: const TextStyle(
                            fontFamily: 'AmiriQuran', fontSize: 20)),
                    trailing: Text('ص $start'),
                    onTap: () => Navigator.pop(context, start),
                  );
                },
              ),
            ),
          ]),
        );
      },
    );
    if (page != null) _controller.jumpToPage(page - 1);
  }

  @override
  Widget build(BuildContext context) {
    final saved = _prefs?.getInt(_wirdKey) == _page;
    final surah = quran.getPageData(_page).first['surah'] as int;
    const gold = Color(0xFFE8C77A);
    const panel = Color(0xF20A3B36);
    return Scaffold(
      body: SafeArea(
        child: Stack(children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () => setState(() => _bars = !_bars),
              // سياق التطبيق RTL، فتقليب الصفحات يكون كالمصحف.
              child: PageView.builder(
                controller: _controller,
                itemCount: quran.totalPagesCount,
                onPageChanged: (i) {
                  setState(() => _page = i + 1);
                  _prefs?.setInt(_pageKey, _page);
                },
                itemBuilder: (_, i) => MushafSheet(i + 1),
              ),
            ),
          ),
          // شريط الحفظ على حافة الصفحة المحفوظة
          if (saved && !_bars)
            const PositionedDirectional(
              top: -6,
              end: 40,
              child: IgnorePointer(
                child: Icon(Icons.bookmark_rounded,
                    size: 52, color: Color(0xFFB3261E)),
              ),
            ),
          if (_bars) ...[
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Material(
                color: panel,
                borderRadius: BorderRadius.circular(22),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Row(children: [
                    IconButton(
                      tooltip: 'رجوع',
                      color: Colors.white,
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Column(children: [
                        Text('سورة ${quran.getSurahNameArabic(surah)}',
                            style: const TextStyle(
                                fontFamily: 'AmiriQuran',
                                fontSize: 20,
                                height: 1.9,
                                color: gold)),
                        Text('صفحة $_page',
                            style: const TextStyle(color: Colors.white)),
                      ]),
                    ),
                    IconButton(
                      tooltip: 'علامة الحفظ',
                      color: saved ? const Color(0xFFFF6B5E) : Colors.white,
                      iconSize: 30,
                      icon: Icon(saved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_add_outlined),
                      onPressed: _toggleBookmark,
                    ),
                    IconButton(
                      tooltip: 'الفهرس',
                      color: Colors.white,
                      icon: const Icon(Icons.format_list_bulleted_rounded),
                      onPressed: _index,
                    ),
                  ]),
                ),
              ),
            ),
            Positioned(
              bottom: 8,
              left: 8,
              right: 8,
              child: Material(
                color: panel,
                borderRadius: BorderRadius.circular(22),
                child: Slider(
                  min: 1,
                  max: 604,
                  activeColor: gold,
                  value: _page.toDouble(),
                  label: '$_page',
                  onChanged: (v) => _controller.jumpToPage(v.round() - 1),
                ),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

/// صفحة بخط مجمع الملك فهد، بنفس أسطر مصحف المدينة.
class MushafSheet extends StatelessWidget {
  const MushafSheet(this.page, {super.key});
  final int page;


  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final paper = dark ? const Color(0xFF111312) : const Color(0xFFFFF9EE);
    final ink = dark ? const Color(0xFFEDE6D6) : const Color(0xFF14110C);
    const frame = Color(0xFFA98B55);
    final parts = quran.getPageData(page);
    final first = parts.first;
    // كل عنوان سورة يأخذ مساحة إضافية، فنطيل الصفحة حتى لا تُقص.
    final headers = parts.where((p) => p['start'] == 1).length;
    final design = Size(392, 760 + (headers > 1 ? (headers - 1) * 75.0 : 0));
    final label = TextStyle(
        fontFamily: 'AmiriQuran', fontSize: 15, height: 1.6, color: ink);

    Widget bar(Widget child) => Container(
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
          decoration: BoxDecoration(
            border: Border.all(color: frame),
            borderRadius: BorderRadius.circular(8),
          ),
          child: child,
        );

    return ColoredBox(
      color: paper,
      child: Column(children: [
        bar(Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
                'الجزء ${quran.getJuzNumber(first['surah'], first['start'])}',
                style: label),
            Text('سورة ${quran.getSurahNameArabic(first['surah'])}',
                style: label),
          ],
        )),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FittedBox(
              child: SizedBox.fromSize(
                size: design,
                // مقاس ثابت ثم تكبير، حتى لا تنكسر الأسطر.
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                      size: design,
                      padding: EdgeInsets.zero,
                      textScaler: TextScaler.noScaling),
                  child: QcfPage(
                    pageNumber: page,
                    theme: QcfThemeData(
                      pageBackgroundColor: paper,
                      verseTextColor: ink,
                      basmalaColor: ink,
                      headerTextColor: const Color(0xFF14110C),
                      verseNumberColor: frame,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        bar(Text('$page', style: label)),
      ]),
    );
  }
}
