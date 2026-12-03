import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio.dart';
import 'settings.dart';

const _channel = MethodChannel('sakina/sounds');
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
    final uri = await _channel.invokeMethod<String>(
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
    final items = _all
        .where((i) => (!_fajrOnly || i.fajr) && i.name.contains(_query))
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text('مكتبة الأذان (${items.length})')),
      bottomNavigationBar: const PlayerBar(),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            Expanded(
              child: TextField(
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search), hintText: 'بحث'),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            const SizedBox(width: 8),
            FilterChip(
              label: const Text('الفجر'),
              selected: _fajrOnly,
              onSelected: (v) => setState(() => _fajrOnly = v),
            ),
          ]),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, i) {
              final item = items[i];
              final uri = _saved[item.url]?.uri;
              final chosen = uri != null &&
                  uri ==
                      (item.fajr
                          ? widget.settings.fajrMuezzin
                          : widget.settings.muezzin);
              return ListTile(
                leading: IconButton(
                  tooltip: 'استماع',
                  icon: const Icon(Icons.play_circle_outline),
                  onPressed: () => _preview(item.url, item.name),
                ),
                title: Text(item.name),
                subtitle: item.fajr ? const Text('أذان الفجر') : null,
                trailing: _busy.contains(item.url)
                    ? const CircularProgressIndicator()
                    : IconButton(
                        tooltip: 'اختيار',
                        icon: Icon(chosen
                            ? Icons.check_circle
                            : uri != null
                                ? Icons.circle_outlined
                                : Icons.download),
                        onPressed: () =>
                            _select(item.url, item.name, item.fajr),
                      ),
              );
            },
          ),
        ),
      ]),
    );
  }
}
