import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'haptics.dart';

class Dhikr {
  const Dhikr(this.text, this.count);
  final String text;
  final int count;
}

class DhikrCategory {
  const DhikrCategory(this.id, this.title, this.items);
  final int id;
  final String title;
  final List<Dhikr> items;
}

// المعرّفات في ملف حصن المسلم.
const afterPrayerId = 27;

Future<List<DhikrCategory>> loadAdhkar() async => [
      for (final c in jsonDecode(
          await rootBundle.loadString('assets/adhkar.json')) as List)
        DhikrCategory(c['id'] as int, c['title'] as String, [
          for (final i in c['items'] as List)
            Dhikr(i['text'] as String, (i['count'] as num).toInt()),
        ]),
    ];

/// أذكار الصباح أو المساء (قاعدة Seen Arabic، رخصة MIT).
Future<void> openTimed(BuildContext context, {required bool morning}) async {
  final data = jsonDecode(
      await rootBundle.loadString('assets/sabah_masaa.json')) as Map;
  final category =
      DhikrCategory(0, morning ? 'أذكار الصباح' : 'أذكار المساء', [
    for (final i in data[morning ? 'morning' : 'evening'] as List)
      Dhikr(i['text'] as String, (i['count'] as num).toInt()),
  ]);
  if (!context.mounted) return;
  Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => DhikrPage(category)));
}

Future<void> openCategory(BuildContext context, int id) async {
  final all = await loadAdhkar();
  if (!context.mounted) return;
  Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => DhikrPage(all.firstWhere((c) => c.id == id))));
}

class HisnPage extends StatefulWidget {
  const HisnPage({super.key});

  @override
  State<HisnPage> createState() => _HisnPageState();
}

class _HisnPageState extends State<HisnPage> {
  late final Future<List<DhikrCategory>> _future = loadAdhkar();
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حصن المسلم')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'ابحث في الأبواب',
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28)),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(
          child: FutureBuilder(
            future: _future,
            builder: (context, snapshot) {
              final all = (snapshot.data ?? const <DhikrCategory>[])
                  .where((c) => c.title.contains(_query))
                  .toList();
              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: all.length,
                itemBuilder: (context, i) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: CircleAvatar(child: Text('${all[i].id}')),
                    title: Text(all[i].title),
                    subtitle: Text('${all[i].items.length} ذكر'),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => DhikrPage(all[i]))),
                  ),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class DhikrPage extends StatefulWidget {
  const DhikrPage(this.category, {super.key});
  final DhikrCategory category;

  @override
  State<DhikrPage> createState() => _DhikrPageState();
}

class _DhikrPageState extends State<DhikrPage> {
  late final List<int> _done = List.filled(widget.category.items.length, 0);
  final _controller = PageController();
  int _index = 0;
  double _size = 22;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _count(int i) {
    final target = widget.category.items[i].count;
    if (_done[i] >= target) return;
    haptic();
    setState(() => _done[i]++);
    if (_done[i] >= target && i < widget.category.items.length - 1) {
      _controller.nextPage(
          duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.category.items;
    final scheme = Theme.of(context).colorScheme;
    final target = items[_index].count;
    final done = _done[_index];
    return Scaffold(
      appBar: AppBar(title: Text(widget.category.title), actions: [
        IconButton(
          tooltip: 'حجم الخط',
          icon: const Icon(Icons.format_size),
          onPressed: () =>
              setState(() => _size = _size >= 30 ? 18 : _size + 4),
        ),
        IconButton(
          tooltip: 'إعادة',
          icon: const Icon(Icons.refresh),
          onPressed: () {
            setState(() => _done.fillRange(0, _done.length, 0));
            _controller.jumpToPage(0);
          },
        ),
      ]),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            Expanded(
              child: LinearProgressIndicator(
                value: (_index + 1) / items.length,
                minHeight: 6,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(width: 10),
            Text('${_index + 1} / ${items.length}',
                textDirection: TextDirection.ltr),
          ]),
        ),
        Expanded(
          child: PageView.builder(
            controller: _controller,
            itemCount: items.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) => Card(
              margin: const EdgeInsets.all(16),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _count(i),
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(22),
                    child: Text(items[i].text,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontFamily: 'AmiriQuran',
                            fontSize: _size,
                            height: 2.1)),
                  ),
                ),
              ),
            ),
          ),
        ),
        Semantics(
          button: true,
          label: 'عدّ الذكر',
          child: GestureDetector(
            onTap: () => _count(_index),
            child: SizedBox.square(
              dimension: 120,
              child: Stack(fit: StackFit.expand, children: [
                CircularProgressIndicator(
                  value: target == 0 ? 1 : done / target,
                  strokeWidth: 8,
                  backgroundColor: scheme.primary.withValues(alpha: 0.15),
                ),
                Container(
                  margin: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: scheme.primary, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: done >= target
                      ? Icon(Icons.check_rounded,
                          size: 48, color: scheme.onPrimary)
                      : Text('$done / $target',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: scheme.onPrimary)),
                ),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ]),
    );
  }
}
