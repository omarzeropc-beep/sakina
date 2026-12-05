import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio.dart';
import 'notifications.dart';
import 'settings.dart';

const _key = 'downloaded_adhans';

class DownloadedAdhan {
  const DownloadedAdhan(this.uri, this.name, this.fajr, this.source);
  final String uri;
  final String name;
  final bool fajr;
  final String source;
}

Future<List<DownloadedAdhan>> downloadedAdhans() async {
  final prefs = await SharedPreferences.getInstance();
  return [
    for (final s in prefs.getStringList(_key) ?? const <String>[])
      if (jsonDecode(s) case final m)
        DownloadedAdhan(m['uri'], m['name'], m['fajr'], m['source']),
  ];
}

/// ينزّل التسجيل ويسجله في أندرويد ليصلح صوتاً للإشعار.
Future<DownloadedAdhan> _download(String url, String name, bool fajr) async {
  final res =
      await http.get(Uri.parse(url)).timeout(const Duration(minutes: 3));
  if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
  final fileName = 'sakina_${DateTime.now().millisecondsSinceEpoch}.mp3';
  final file = File('${Directory.systemTemp.path}/$fileName');
  await file.writeAsBytes(res.bodyBytes);
  try {
    final uri = await native.invokeMethod<String>(
        'register', {'path': file.path, 'name': fileName});
    final item = DownloadedAdhan(uri!, name, fajr, url);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, [
      ...prefs.getStringList(_key) ?? const <String>[],
      jsonEncode({'uri': uri, 'name': name, 'fajr': fajr, 'source': url}),
    ]);
    return item;
  } finally {
    if (await file.exists()) await file.delete();
  }
}

class AdhanLibraryPage extends StatefulWidget {
  const AdhanLibraryPage({super.key, required this.settings});
  final AppSettings settings;

  @override
  State<AdhanLibraryPage> createState() => _AdhanLibraryPageState();
}

class _AdhanLibraryPageState extends State<AdhanLibraryPage> {
  List<({String name, bool fajr, String url})> _all = [];
  Map<String, DownloadedAdhan> _saved = {};
  final _busy = <String>{};
  String _query = '';
  bool _fajrOnly = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = jsonDecode(
        await rootBundle.loadString('assets/adhan_catalog.json'));
    final saved = await downloadedAdhans();
    if (!mounted) return;
    setState(() {
      _all = [
        for (final i in data['items'] as List)
          (
            name: i['name'] as String,
            fajr: i['fajr'] as bool,
            url: '${data['base']}${i['file']}',
          ),
      ];
      _saved = {for (final d in saved) d.source: d};
    });
  }

  void _message(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  Future<void> _preview(String url, String name) async {
    try {
      await player.setAudioSource(AudioSource.uri(Uri.parse(url),
          tag: MediaItem(id: url, title: name, artist: 'أذان')));
      player.play();
    } catch (_) {
      if (mounted) _message('تعذر التشغيل، تأكد من الإنترنت');
    }
  }

  Future<void> _select(String url, String name, bool fajr) async {
    setState(() => _busy.add(url));
    try {
      final item = _saved[url] ?? await _download(url, name, fajr);
      _saved[url] = item;
      if (fajr) {
        await widget.settings.setFajrMuezzin(item.uri);
      } else {
        await widget.settings.setMuezzin(item.uri);
      }
      if (mounted) {
        _message(fajr ? 'تم اختياره لأذان الفجر' : 'تم اختياره لأذان الصلوات');
      }
    } catch (_) {
      if (mounted) _message('تعذر التنزيل (يتطلب أندرويد 10 أو أحدث)');
    } finally {
      if (mounted) setState(() => _busy.remove(url));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = _all
        .where((i) => i.fajr == _fajrOnly && i.name.contains(_query))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('اختيار صوت الأذان')),
      bottomNavigationBar: const PlayerBar(),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('أذان الصلوات')),
                ButtonSegment(value: true, label: Text('أذان الفجر')),
              ],
              selected: {_fajrOnly},
              onSelectionChanged: (s) => setState(() => _fajrOnly = s.first),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                'اضغط «استماع» للتجربة، ثم «اختيار» ليصبح '
                '${_fajrOnly ? 'أذان الفجر' : 'أذان الصلوات'}',
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.primary),
              ),
            ),
            TextField(
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'ابحث باسم المؤذن'),
              onChanged: (v) => setState(() => _query = v),
            ),
          ]),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final item = items[i];
              final uri = _saved[item.url]?.uri;
              final chosen = uri != null &&
                  uri ==
                      (item.fajr
                          ? widget.settings.fajrMuezzin
                          : widget.settings.muezzin);
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                color: chosen ? scheme.primary.withValues(alpha: 0.16) : null,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(children: [
                    Text(item.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            icon: const Icon(Icons.play_arrow),
                            label: const Text('استماع'),
                            onPressed: () => _preview(item.url, item.name),
                          ),
                          const SizedBox(width: 10),
                          FilledButton.icon(
                            icon: _busy.contains(item.url)
                                ? const SizedBox.square(
                                    dimension: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : Icon(chosen
                                    ? Icons.check_circle
                                    : Icons.notifications_active),
                            label: Text(chosen ? 'المختار حالياً' : 'اختيار'),
                            onPressed: chosen || _busy.contains(item.url)
                                ? null
                                : () => _select(
                                    item.url, item.name, item.fajr),
                          ),
                        ]),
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
