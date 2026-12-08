import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qcf_quran/qcf_quran.dart' show QcfPage, QcfThemeData;
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';

import 'audio.dart';
import 'ayah_sheet.dart';
import 'mushaf_data.dart';
import 'quran_search.dart';
import 'wird.dart';

const _pageKey = 'mushaf_page';

// صفحات بداية الأجزاء في مصحف المدينة.
const _juzPages = [
  1, 22, 42, 62, 82, 102, 121, 142, 162, 182, 201, 222, 242, 262, 282,
  302, 322, 342, 362, 382, 402, 422, 442, 462, 482, 502, 522, 542, 562, 582
];

/// خلفيات الصفحة الأربع: (الاسم، الورق، الحبر).
const mushafPapers = <(String, Color, Color)>[
  ('كريمي', Color(0xFFFFF9EE), Color(0xFF14110C)),
  ('أبيض', Color(0xFFFFFFFF), Color(0xFF000000)),
  ('أخضر هادئ', Color(0xFFE9F2E4), Color(0xFF10200F)),
  ('ورق قديم', Color(0xFFF0DFBC), Color(0xFF2A1B08)),
];
const _nightPaper = Color(0xFF0D0F0E);
const _nightInk = Color(0xFFE6DFCF);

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

  Future<void> _open(int page, [(int, int)? ayah]) async {
    // التنقل الرئيسي حتى يختفي الشريط السفلي أثناء القراءة.
    await Navigator.of(context, rootNavigator: true)
        .push(MaterialPageRoute<void>(builder: (_) => _Reader(page, ayah)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final prefs = _prefs;
    final last = prefs?.getInt(_pageKey);
    final surahs = [
      for (var s = 1; s <= 114; s++)
        if (quran.getSurahNameArabic(s).contains(_query)) s,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('المصحف الشريف'), actions: [
        IconButton(
          tooltip: 'البحث بالكلمة',
          icon: const Icon(Icons.manage_search),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => QuranSearchPage(
                  onOpen: (s, a) =>
                      _open(quran.getPageNumber(s, a), (s, a))))),
        ),
      ]),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            if (last != null) ...[
              Expanded(
                child: FilledButton.tonalIcon(
                  icon: const Icon(Icons.history),
                  label: Text('آخر قراءة ($last)'),
                  onPressed: () => _open(last),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: FilledButton.icon(
                icon: const Icon(Icons.auto_stories),
                label: const Text('الورد اليومي'),
                onPressed: () async {
                  await Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => WirdPage(onRead: _open)));
                  if (mounted) setState(() {});
                },
              ),
            ),
          ]),
        ),
        if (prefs != null)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(children: [
              for (final type in MarkType.values)
                if (markPage(prefs, type) case final page?)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8, top: 6),
                    child: ActionChip(
                      avatar: Icon(Icons.bookmark, color: markColors[type]),
                      label: Text('${markNames[type]} ($page)'),
                      onPressed: () => _open(page),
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

const markColors = {
  MarkType.reading: Color(0xFF2E7D32),
  MarkType.memorize: Color(0xFFB3261E),
  MarkType.review: Color(0xFF1565C0),
  MarkType.tadabbur: Color(0xFF8E24AA),
};

class _Reader extends StatefulWidget {
  const _Reader(this.initialPage, [this.found]);
  final int initialPage;
  // آية جاءت من البحث فتظلل.
  final (int, int)? found;

  @override
  State<_Reader> createState() => _ReaderState();
}

class _ReaderState extends State<_Reader> {
  late final _controller = PageController(initialPage: widget.initialPage - 1);
  late int _page = widget.initialPage;
  SharedPreferences? _prefs;
  bool _bars = false;
  bool _zoomed = false;
  int _pointers = 0;
  late (int, int)? _selected = widget.found;

  bool get _night =>
      _prefs?.getBool('mushaf_night') ??
      Theme.of(context).brightness == Brightness.dark;
  int get _paper => _prefs?.getInt('mushaf_paper') ?? 0;
  double get _size => _prefs?.getDouble('mushaf_size') ?? 1;

  Future<void> _resize(double value) async {
    await _prefs?.setDouble('mushaf_size', value.clamp(0.7, 1.0));
    if (mounted) setState(() {});
  }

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
    // لا مشغل ظاهر خارج المصحف لتلاوة الآيات، فتتوقف عند الخروج.
    if (isAyahAudio(player.sequenceState)) stopAyahAudio();
    _controller.dispose();
    super.dispose();
  }

  List<MarkType> get _marksHere => [
        if (_prefs case final p?)
          for (final type in MarkType.values)
            if (markPage(p, type) == _page) type,
      ];

  Future<void> _marks() async {
    final prefs = _prefs;
    if (prefs == null) return;
    final target = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('علامات المصحف • صفحة $_page',
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            for (final type in MarkType.values)
              ListTile(
                leading: Icon(Icons.bookmark_rounded, color: markColors[type]),
                title: Text('علامة ${markNames[type]}'),
                subtitle: Text(switch (markPage(prefs, type)) {
                  null => 'غير محددة',
                  final page => 'محفوظة في صفحة $page',
                }),
                onTap: switch (markPage(prefs, type)) {
                  null => null,
                  final page => () => Navigator.pop(context, page),
                },
                trailing: FilledButton.tonal(
                  onPressed: () async {
                    await setMark(prefs, type,
                        markPage(prefs, type) == _page ? null : _page);
                    update(() {});
                  },
                  child: Text(
                      markPage(prefs, type) == _page ? 'إزالة' : 'ضع هنا'),
                ),
              ),
          ]),
        ),
      ),
    );
    if (target != null) _controller.jumpToPage(target - 1);
    if (mounted) setState(() {});
  }

  Future<void> _look() async {
    final prefs = _prefs;
    if (prefs == null) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          Future<void> apply(Future<void> Function() change) async {
            await change();
            if (mounted) setState(() {});
            update(() {});
          }

          return SafeArea(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: const Text('الوضع الليلي'),
                value: _night,
                onChanged: (v) =>
                    apply(() => prefs.setBool('mushaf_night', v)),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (var i = 0; i < mushafPapers.length; i++)
                      InkWell(
                        onTap: () => apply(() async {
                          await prefs.setInt('mushaf_paper', i);
                          await prefs.setBool('mushaf_night', false);
                        }),
                        child: Column(children: [
                          CircleAvatar(
                            backgroundColor: mushafPapers[i].$2,
                            child: Icon(
                              !_night && i == _paper ? Icons.check : null,
                              color: mushafPapers[i].$3,
                            ),
                          ),
                          Text(mushafPapers[i].$1),
                        ]),
                      ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.photo_size_select_small),
                title: const Text('حجم الصفحة'),
                subtitle: Slider(
                  min: 0.7,
                  max: 1,
                  divisions: 6,
                  value: _size,
                  label: '${(_size * 100).round()}%',
                  onChanged: (v) => apply(() => _resize(v)),
                ),
              ),
              const Text('أو بإصبعين على الصفحة: باعد للتكبير وقرب للتصغير'),
              const SizedBox(height: 12),
            ]),
          );
        },
      ),
    );
  }

  Future<void> _ayah(int surah, int ayah) async {
    HapticFeedback.selectionClick();
    setState(() => _selected = (surah, ayah));
    await showAyahSheet(context, surah, ayah);
    if (mounted) setState(() => _selected = null);
  }

  Future<void> _index() async {
    final current = quran.getPageData(_page).first['surah'] as int;
    final page = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        return SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.75,
          child: DefaultTabController(
            length: 2,
            child: Column(children: [
              const TabBar(tabs: [Tab(text: 'السور'), Tab(text: 'الأجزاء')]),
              Expanded(
                child: TabBarView(children: [
                  ListView.builder(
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
                  ListView.builder(
                    itemCount: 30,
                    itemBuilder: (context, i) {
                      final start = _juzPages[i];
                      return ListTile(
                        leading: CircleAvatar(child: Text('${i + 1}')),
                        title: Text('الجزء ${i + 1}'),
                        trailing: Text('ص $start'),
                        onTap: () => Navigator.pop(context, start),
                      );
                    },
                  ),
                ]),
              ),
            ]),
          ),
        );
      },
    );
    if (page != null) _controller.jumpToPage(page - 1);
  }

  void _pointer(int change) {
    final before = _pointers >= 2;
    _pointers = (_pointers + change).clamp(0, 10);
    if (before != _pointers >= 2) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final marks = _marksHere;
    final surah = quran.getPageData(_page).first['surah'] as int;
    final night = _night;
    final paper = night ? _nightPaper : mushafPapers[_paper].$2;
    final ink = night ? _nightInk : mushafPapers[_paper].$3;
    const gold = Color(0xFFE8C77A);
    const panel = Color(0xF20A3B36);
    return Scaffold(
      backgroundColor: paper,
      body: SafeArea(
        child: Stack(children: [
          Positioned.fill(
            // عند وضع إصبعين يتوقف التقليب حتى يعمل التكبير.
            child: Listener(
              onPointerDown: (_) => _pointer(1),
              onPointerUp: (_) => _pointer(-1),
              onPointerCancel: (_) => _pointer(-1),
              child: GestureDetector(
                onTap: () => setState(() => _bars = !_bars),
                // سياق التطبيق RTL، فتقليب الصفحات يكون كالمصحف.
                child: PageView.builder(
                  controller: _controller,
                  itemCount: quran.totalPagesCount,
                  // يجهز الصفحة المجاورة مسبقاً فيصبح التقليب أخف.
                  allowImplicitScrolling: true,
                  physics: _zoomed || _pointers >= 2
                      ? const NeverScrollableScrollPhysics()
                      : null,
                  onPageChanged: (i) {
                    setState(() {
                      _page = i + 1;
                      _zoomed = false;
                    });
                    _prefs?.setInt(_pageKey, _page);
                  },
                  itemBuilder: (_, i) => _Zoomable(
                    key: ValueKey(i),
                    onZoom: (z) {
                      if (z != _zoomed) setState(() => _zoomed = z);
                    },
                    onShrink: (factor) => _resize(_size * factor),
                    onEnlarge: _size < 1 ? () => _resize(1) : null,
                    child: Transform.scale(
                      scale: _size,
                      child: RepaintBoundary(
                      child: MushafSheet(
                        i + 1,
                        paper: paper,
                        ink: ink,
                        selected: _selected,
                        onAyah: _ayah,
                      ),
                    ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // شريط العلامة على حافة الصفحة المحفوظة
          if (!_bars)
            for (var i = 0; i < marks.length; i++)
              PositionedDirectional(
                top: -8,
                end: 30.0 + i * 24,
                child: IgnorePointer(
                  child: Icon(Icons.bookmark_rounded,
                      size: 40, color: markColors[marks[i]]),
                ),
              ),
          // زر العلامات أسفل الصفحة
          if (!_bars)
            PositionedDirectional(
              bottom: 0,
              start: 14,
              child: IconButton(
                tooltip: 'العلامات',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                    marks.isEmpty
                        ? Icons.bookmark_add_outlined
                        : Icons.bookmark_rounded,
                    color: marks.isEmpty
                        ? const Color(0xFFA98B55)
                        : markColors[marks.first]),
                onPressed: _marks,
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
                      tooltip: 'الإضاءة والخلفية',
                      color: Colors.white,
                      icon: const Icon(Icons.palette_outlined),
                      onPressed: _look,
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
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  _PageSlider(
                    page: _page,
                    onPicked: (p) => _controller.jumpToPage(p - 1),
                  ),
                  const _AyahControls(),
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: gold),
                    icon: const Icon(Icons.bookmarks_outlined),
                    label: const Text('العلامات'),
                    onPressed: _marks,
                  ),
                  const Text('اضغط مطولاً على أي آية للاستماع والتفسير',
                      style: TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 6),
                ]),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

/// تحكم صغير بتلاوة الآيات، يظهر فقط مع أشرطة المصحف.
class _AyahControls extends StatelessWidget {
  const _AyahControls();

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: player.sequenceStateStream,
        builder: (context, state) {
          if (!isAyahAudio(state.data)) return const SizedBox.shrink();
          return StreamBuilder(
            stream: player.playerStateStream,
            builder: (context, snapshot) {
              final playing = snapshot.data?.playing ?? false;
              return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                IconButton(
                  tooltip: 'تشغيل أو إيقاف مؤقت',
                  color: Colors.white,
                  icon: Icon(playing
                      ? Icons.pause_circle_outline
                      : Icons.play_circle_outline),
                  onPressed: playing ? player.pause : player.play,
                ),
                IconButton(
                  tooltip: 'إيقاف التلاوة',
                  color: Colors.white,
                  icon: const Icon(Icons.stop_circle_outlined),
                  onPressed: stopAyahAudio,
                ),
              ]);
            },
          );
        },
      );
}

/// السحب لا ينقل الصفحات إلا عند رفع الإصبع، حتى لا يثقل الجهاز.
class _PageSlider extends StatefulWidget {
  const _PageSlider({required this.page, required this.onPicked});
  final int page;
  final ValueChanged<int> onPicked;

  @override
  State<_PageSlider> createState() => _PageSliderState();
}

class _PageSliderState extends State<_PageSlider> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final value = _drag ?? widget.page.toDouble();
    return Row(children: [
      Expanded(
        child: Slider(
          min: 1,
          max: 604,
          activeColor: const Color(0xFFE8C77A),
          value: value,
          onChanged: (v) => setState(() => _drag = v),
          onChangeEnd: (v) {
            setState(() => _drag = null);
            widget.onPicked(v.round());
          },
        ),
      ),
      Padding(
        padding: const EdgeInsetsDirectional.only(end: 14),
        child: Text('${value.round()}',
            style: const TextStyle(color: Colors.white)),
      ),
    ]);
  }
}

class _Zoomable extends StatefulWidget {
  const _Zoomable(
      {super.key,
      required this.child,
      required this.onZoom,
      required this.onShrink,
      this.onEnlarge});
  final Widget child;
  final ValueChanged<bool> onZoom;
  final ValueChanged<double> onShrink;
  final VoidCallback? onEnlarge;

  @override
  State<_Zoomable> createState() => _ZoomableState();
}

class _ZoomableState extends State<_Zoomable> {
  final _transform = TransformationController();
  bool _zoomed = false;
  double _pinch = 1;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => InteractiveViewer(
        transformationController: _transform,
        maxScale: 3,
        panEnabled: _zoomed,
        onInteractionStart: (_) => _pinch = 1,
        onInteractionUpdate: (d) {
          if (d.pointerCount > 1) _pinch = d.scale;
        },
        onInteractionEnd: (_) {
          // صفحة مصغرة تعود لحجمها أولاً، ثم يبدأ التكبير.
          if (!_zoomed && _pinch < 0.92) {
            widget.onShrink(_pinch);
            _pinch = 1;
          } else if (_pinch > 1.08 && widget.onEnlarge != null) {
            widget.onEnlarge!();
            _transform.value = Matrix4.identity();
            _pinch = 1;
            return;
          }
          final zoomed = _transform.value.getMaxScaleOnAxis() > 1.02;
          if (!zoomed) _transform.value = Matrix4.identity();
          setState(() => _zoomed = zoomed);
          widget.onZoom(zoomed);
        },
        child: widget.child,
      );
}

/// صفحة بخط مجمع الملك فهد، بنفس أسطر مصحف المدينة.
class MushafSheet extends StatelessWidget {
  const MushafSheet(this.page,
      {super.key, this.paper, this.ink, this.selected, this.onAyah});
  final int page;
  final Color? paper;
  final Color? ink;
  final (int, int)? selected;
  final void Function(int surah, int ayah)? onAyah;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final paper =
        this.paper ?? (dark ? _nightPaper : mushafPapers.first.$2);
    final ink = this.ink ?? (dark ? _nightInk : mushafPapers.first.$3);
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
                    onLongPress: onAyah,
                    verseBackgroundColor: (s, a) => selected == (s, a)
                        ? const Color(0x55E8C77A)
                        : null,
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
