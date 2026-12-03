import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:quran/quran.dart' as quran;

final player = AudioPlayer();

Future<List<dynamic>> _fetch(String path, String key) async {
  final res = await http
      .get(Uri.parse('https://mp3quran.net/api/v3/$path?language=ar'))
      .timeout(const Duration(seconds: 20));
  if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
  return jsonDecode(utf8.decode(res.bodyBytes))[key] as List;
}

Future<void> _play(
    BuildContext context, List<AudioSource> sources, int index) async {
  try {
    await player.setAudioSources(sources, initialIndex: index);
    player.play();
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر التشغيل، تأكد من الإنترنت')));
    }
  }
}

AudioSource _source(String url, String title, String artist) => AudioSource.uri(
    Uri.parse(url),
    tag: MediaItem(id: url, title: title, artist: artist));

/// قائمة من الإنترنت مع بحث ومشغل أسفلها.
class _ListScreen extends StatefulWidget {
  const _ListScreen(
      {required this.title,
      required this.path,
      required this.dataKey,
      required this.onTap});
  final String title;
  final String path;
  final String dataKey;
  final void Function(BuildContext, List<dynamic>, int) onTap;

  @override
  State<_ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends State<_ListScreen> {
  late Future<List<dynamic>> _future = _fetch(widget.path, widget.dataKey);
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      bottomNavigationBar: const PlayerBar(),
      body: FutureBuilder(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: FilledButton(
                onPressed: () => setState(
                    () => _future = _fetch(widget.path, widget.dataKey)),
                child: const Text('تعذر التحميل، أعد المحاولة'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data!
              .where((e) => (e['name'] as String).contains(_query))
              .toList();
          return Column(children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search), hintText: 'بحث'),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, i) => ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.mic)),
                  title: Text(items[i]['name'] as String),
                  onTap: () => widget.onTap(context, items, i),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

class RadioPage extends StatelessWidget {
  const RadioPage({super.key});

  @override
  Widget build(BuildContext context) => _ListScreen(
        title: 'إذاعة القرآن الكريم',
        path: 'radios',
        dataKey: 'radios',
        onTap: (context, items, i) => _play(
            context,
            [_source(items[i]['url'], items[i]['name'], 'إذاعة')],
            0),
      );
}

class RecitersPage extends StatelessWidget {
  const RecitersPage({super.key});

  @override
  Widget build(BuildContext context) => _ListScreen(
        title: 'التلاوات القرآنية',
        path: 'reciters',
        dataKey: 'reciters',
        onTap: (context, items, i) => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => _ReciterPage(items[i]))),
      );
}

class _ReciterPage extends StatelessWidget {
  const _ReciterPage(this.reciter);
  final dynamic reciter;

  @override
  Widget build(BuildContext context) {
    final moshaf = reciter['moshaf'][0];
    final surahs =
        (moshaf['surah_list'] as String).split(',').map(int.parse).toList();
    final name = reciter['name'] as String;
    final sources = [
      for (final s in surahs)
        _source('${moshaf['server']}${s.toString().padLeft(3, '0')}.mp3',
            'سورة ${quran.getSurahNameArabic(s)}', name),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      bottomNavigationBar: const PlayerBar(),
      body: ListView.builder(
        itemCount: surahs.length,
        itemBuilder: (context, i) => ListTile(
          leading: CircleAvatar(child: Text('${surahs[i]}')),
          title: Text('سورة ${quran.getSurahNameArabic(surahs[i])}'),
          trailing: const Icon(Icons.play_arrow),
          onTap: () => _play(context, sources, i),
        ),
      ),
    );
  }
}

class PlayerBar extends StatelessWidget {
  const PlayerBar({super.key});

  String _format(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: player.sequenceStateStream,
      builder: (context, state) {
        final item = state.data?.currentSource?.tag as MediaItem?;
        if (item == null) return const SizedBox.shrink();
        return Material(
          elevation: 8,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('${item.title} • ${item.artist}'),
                StreamBuilder(
                  stream: player.positionStream,
                  builder: (context, snapshot) {
                    final total = player.duration;
                    final pos = snapshot.data ?? Duration.zero;
                    // البث المباشر ليس له مدة.
                    if (total == null || total == Duration.zero) {
                      return const SizedBox.shrink();
                    }
                    return Row(children: [
                      Text(_format(pos)),
                      Expanded(
                        child: Slider(
                          max: total.inMilliseconds.toDouble(),
                          value: pos.inMilliseconds
                              .clamp(0, total.inMilliseconds)
                              .toDouble(),
                          onChanged: (v) => player
                              .seek(Duration(milliseconds: v.round())),
                        ),
                      ),
                      Text(_format(total)),
                    ]);
                  },
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  textDirection: TextDirection.ltr,
                  children: [
                    IconButton(
                        icon: const Icon(Icons.skip_previous),
                        onPressed: player.seekToPrevious),
                    StreamBuilder(
                      stream: player.playerStateStream,
                      builder: (context, snapshot) {
                        final playing = snapshot.data?.playing ?? false;
                        return IconButton.filled(
                          iconSize: 32,
                          icon: Icon(
                              playing ? Icons.pause : Icons.play_arrow),
                          onPressed: playing ? player.pause : player.play,
                        );
                      },
                    ),
                    IconButton(
                        icon: const Icon(Icons.skip_next),
                        onPressed: player.seekToNext),
                    IconButton(
                        icon: const Icon(Icons.stop),
                        onPressed: player.stop),
                  ],
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}
