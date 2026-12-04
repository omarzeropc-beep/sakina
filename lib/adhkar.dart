import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
const morningEveningId = 1;
const afterPrayerId = 27;

Future<List<DhikrCategory>> loadAdhkar() async => [
      for (final c in jsonDecode(
          await rootBundle.loadString('assets/adhkar.json')) as List)
        DhikrCategory(c['id'] as int, c['title'] as String, [
          for (final i in c['items'] as List)
            Dhikr(i['text'] as String, (i['count'] as num).toInt()),
        ]),
    ];

Future<void> openCategory(BuildContext context, int id) async {
  final all = await loadAdhkar();
  if (!context.mounted) return;
  Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => DhikrPage(all.firstWhere((c) => c.id == id))));
}

class HisnPage extends StatelessWidget {
  const HisnPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حصن المسلم')),
      body: FutureBuilder(
        future: loadAdhkar(),
        builder: (context, snapshot) {
          final all = snapshot.data ?? const <DhikrCategory>[];
          return ListView.builder(
            itemCount: all.length,
            itemBuilder: (context, i) => ListTile(
              title: Text(all[i].title),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => DhikrPage(all[i]))),
            ),
          );
        },
      ),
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
  double _size = 21;

  @override
  Widget build(BuildContext context) {
    final items = widget.category.items;
    final scheme = Theme.of(context).colorScheme;
    var finished = 0;
    for (var i = 0; i < items.length; i++) {
      if (_done[i] >= items[i].count) finished++;
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.category.title), actions: [
        IconButton(
          tooltip: 'حجم الخط',
          icon: const Icon(Icons.format_size),
          onPressed: () =>
              setState(() => _size = _size >= 29 ? 17 : _size + 4),
        ),
        IconButton(
          tooltip: 'إعادة',
          icon: const Icon(Icons.refresh),
          onPressed: () =>
              setState(() => _done.fillRange(0, _done.length, 0)),
        ),
      ]),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(children: [
            Expanded(
              child: LinearProgressIndicator(
                value: items.isEmpty ? 0 : finished / items.length,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(width: 10),
            Text('$finished / ${items.length}'),
          ]),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final left = items[i].count - _done[i];
              final done = left <= 0;
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                  side: BorderSide(
                      color:
                          done ? scheme.primary : scheme.outlineVariant),
                ),
                child: InkWell(
                  onTap: done
                      ? null
                      : () {
                          HapticFeedback.lightImpact();
                          setState(() => _done[i]++);
                        },
                  child: Column(children: [
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Text(items[i].text,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontFamily: 'AmiriQuran',
                              fontSize: _size,
                              height: 2)),
                    ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      color: done
                          ? scheme.primary
                          : scheme.primaryContainer,
                      child: Text(
                        done ? '✓ تم' : 'اضغط للعد • المتبقي $left',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: done
                                ? scheme.onPrimary
                                : scheme.onPrimaryContainer),
                      ),
                    ),
                  ]),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}
