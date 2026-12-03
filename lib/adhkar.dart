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

  @override
  Widget build(BuildContext context) {
    final items = widget.category.items;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.category.title)),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: items.length,
        itemBuilder: (context, i) {
          final left = items[i].count - _done[i];
          return Card(
            clipBehavior: Clip.antiAlias,
            color: left <= 0 ? scheme.primaryContainer : null,
            child: InkWell(
              onTap: left <= 0
                  ? null
                  : () {
                      HapticFeedback.lightImpact();
                      setState(() => _done[i]++);
                    },
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(children: [
                  Text(items[i].text,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontFamily: 'AmiriQuran', fontSize: 20, height: 2)),
                  const SizedBox(height: 12),
                  CircleAvatar(
                    child: left <= 0
                        ? const Icon(Icons.check)
                        : Text('$left'),
                  ),
                ]),
              ),
            ),
          );
        },
      ),
    );
  }
}
