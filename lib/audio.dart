import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';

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

UriAudioSource _source(String url, String title, String artist) => AudioSource.uri(
    Uri.parse(url),
    tag: MediaItem(id: url, title: title, artist: artist));

const _cairoName = 'إذاعة القرآن الكريم من القاهرة';
const _cairoUrl = 'https://stream.radiojar.com/8s5u5tpdtwzuv';
const _favKey = 'favorite_reciters';

Widget _error(VoidCallback retry) => Center(
      child: FilledButton(
          onPressed: retry, child: const Text('تعذر التحميل، أعد المحاولة')),
    );

Widget _search(ValueChanged<String> onChanged) => Padding(
      padding: const EdgeInsets.all(12),
      child: TextField(
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: 'بحث',
          filled: true,
          border: OutlineInputBorder(
              borderSide: BorderSide.none,
              borderRadius: BorderRadius.circular(28)),
        ),
        onChanged: onChanged,
      ),
    );

class RadioPage extends StatefulWidget {
  const RadioPage({super.key});

  @override
  State<RadioPage> createState() => _RadioPageState();
}

class _RadioPageState extends State<RadioPage> {
  late Future<List<dynamic>> _future = _fetch('radios', 'radios');
  String _query = '';

  @override
  void initState() {
    super.initState();
    _saveStations();
  }

  // قائمة المحطات التي يقلّب بينها ودجيت الإذاعة.
  Future<void> _saveStations() async {
    try {
      final all = await _future;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          'widget_stations',
          jsonEncode([
            for (final e in all.take(40)) [e['name'], e['url']],
          ]));
    } catch (_) {}
  }

  void _listen(String url, String name) =>
      _play(context, [_source(url, name, 'إذاعة')], 0);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('إذاعة القرآن الكريم')),
      bottomNavigationBar: const PlayerBar(),
      body: Column(children: [
        // إذاعة القاهرة ثابتة في الأعلى.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Material(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(24),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () => _listen(_cairoUrl, _cairoName),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(children: [
                  Icon(Icons.radio, size: 40, color: scheme.onPrimary),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(_cairoName,
                        style: TextStyle(
                            color: scheme.onPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.bold)),
                  ),
                  Icon(Icons.play_circle_fill,
                      size: 48, color: scheme.onPrimary),
                ]),
              ),
            ),
          ),
        ),
        _search((v) => setState(() => _query = v)),
        Expanded(
          child: FutureBuilder(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _error(() =>
                    setState(() => _future = _fetch('radios', 'radios')));
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final items = snapshot.data!
                  .where((e) => (e['name'] as String).contains(_query))
                  .toList();
              return ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, i) => Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.sensors)),
                    title: Text(items[i]['name'] as String),
                    trailing: const Icon(Icons.play_arrow),
                    onTap: () => _listen(items[i]['url'] as String,
                        items[i]['name'] as String),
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

class RecitersPage extends StatefulWidget {
  const RecitersPage({super.key});

  @override
  State<RecitersPage> createState() => _RecitersPageState();
}

class _RecitersPageState extends State<RecitersPage> {
  late Future<List<dynamic>> _future = _fetch('reciters', 'reciters');
  Set<String> _favorites = {};
  bool _onlyFavorites = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) {
        setState(() => _favorites = {...?p.getStringList(_favKey)});
      }
    });
  }

  Future<void> _toggle(String id) async {
    setState(() => _favorites.remove(id) || _favorites.add(id));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favKey, _favorites.toList());
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('القراء')),
      bottomNavigationBar: const PlayerBar(),
      body: Column(children: [
        _search((v) => setState(() => _query = v)),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('كل القراء')),
            ButtonSegment(value: true, label: Text('المفضلة')),
          ],
          selected: {_onlyFavorites},
          onSelectionChanged: (s) => setState(() => _onlyFavorites = s.first),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: FutureBuilder(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _error(() => setState(
                    () => _future = _fetch('reciters', 'reciters')));
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final items = snapshot.data!
                  .where((e) =>
                      (e['name'] as String).contains(_query) &&
                      (!_onlyFavorites || _favorites.contains('${e['id']}')))
                  .toList();
              if (items.isEmpty) {
                return const Center(child: Text('لا توجد نتائج'));
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                itemCount: items.length,
                itemBuilder: (context, i) {
                  final r = items[i];
                  final favorite = _favorites.contains('${r['id']}');
                  final moshaf = r['moshaf'] as List;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      contentPadding: const EdgeInsetsDirectional.only(
                          start: 12, end: 4, top: 4, bottom: 4),
                      leading: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: LinearGradient(colors: [
                            scheme.primary,
                            Color.lerp(scheme.primary, Colors.black, 0.45)!,
                          ]),
                        ),
                        child: const Icon(Icons.mic_rounded,
                            color: Color(0xFFE8C77A)),
                      ),
                      title: Text(r['name'] as String,
                          style:
                              const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                          moshaf.length > 1
                              ? '${moshaf.length} روايات ومصاحف'
                              : moshaf.first['name'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      trailing: IconButton(
                        tooltip: 'المفضلة',
                        icon: Icon(
                            favorite
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            color: favorite ? Colors.amber : null),
                        onPressed: () => _toggle('${r['id']}'),
                      ),
                      onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                              builder: (_) => _ReciterPage(r))),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _ReciterPage extends StatefulWidget {
  const _ReciterPage(this.reciter);
  final dynamic reciter;

  @override
  State<_ReciterPage> createState() => _ReciterPageState();
}

class _ReciterPageState extends State<_ReciterPage> {
  int _moshaf = 0;

  @override
  Widget build(BuildContext context) {
    final all = widget.reciter['moshaf'] as List;
    final moshaf = all[_moshaf];
    final surahs =
        (moshaf['surah_list'] as String).split(',').map(int.parse).toList();
    final name = widget.reciter['name'] as String;
    final sources = [
      for (final s in surahs)
        _source('${moshaf['server']}${s.toString().padLeft(3, '0')}.mp3',
            'سورة ${quran.getSurahNameArabic(s)}', name),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      bottomNavigationBar: const PlayerBar(),
      body: Column(children: [
        if (all.length > 1)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButton<int>(
              isExpanded: true,
              value: _moshaf,
              items: [
                for (var i = 0; i < all.length; i++)
                  DropdownMenuItem(
                      value: i,
                      child: Text(all[i]['name'] as String,
                          overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => _moshaf = v!),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: FilledButton.icon(
            icon: const Icon(Icons.play_arrow),
            label: const Text('تشغيل الكل'),
            onPressed: () => _play(context, sources, 0),
          ),
        ),
        Expanded(
          child: StreamBuilder(
            stream: player.sequenceStateStream,
            builder: (context, state) {
              final playing =
                  (state.data?.currentSource?.tag as MediaItem?)?.id;
              return ListView.builder(
                itemCount: surahs.length,
                itemBuilder: (context, i) {
                  final active =
                      playing == (sources[i].tag as MediaItem).id;
                  return ListTile(
                    selected: active,
                    leading: CircleAvatar(child: Text('${surahs[i]}')),
                    title: Text(
                        'سورة ${quran.getSurahNameArabic(surahs[i])}',
                        style: const TextStyle(
                            fontFamily: 'AmiriQuran', fontSize: 19)),
                    trailing: Icon(
                        active ? Icons.graphic_eq : Icons.play_circle_outline),
                    onTap: () => _play(context, sources, i),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}

class PlayerBar extends StatelessWidget {
  const PlayerBar({super.key});

  String _format(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final sec = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$m:$sec' : '$m:$sec';
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return StreamBuilder(
      stream: player.sequenceStateStream,
      builder: (context, state) {
        final item = state.data?.currentSource?.tag as MediaItem?;
        if (item == null) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.fromLTRB(8, 0, 8, 4),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color, Color.lerp(color, Colors.black, 0.6)!],
            ),
          ),
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              activeTrackColor: const Color(0xFFE8C77A),
              inactiveTrackColor: Colors.white24,
              thumbColor: const Color(0xFFE8C77A),
              thumbShape:
                  const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape:
                  const RoundSliderOverlayShape(overlayRadius: 14),
            ),
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: Colors.white),
              child: IconTheme(
                data: const IconThemeData(color: Colors.white),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold)),
                  Text(item.artist ?? '',
                      style: const TextStyle(color: Colors.white70)),
                  StreamBuilder(
                    stream: player.positionStream,
                    builder: (context, snapshot) {
                      final total = player.duration;
                      final pos = snapshot.data ?? Duration.zero;
                      // البث المباشر ليس له مدة.
                      if (total == null || total == Duration.zero) {
                        return const Padding(
                          padding: EdgeInsets.all(4),
                          child: Text('● بث مباشر',
                              style: TextStyle(color: Color(0xFFE8C77A))),
                        );
                      }
                      return Row(
                          textDirection: TextDirection.ltr,
                          children: [
                            Text(_format(pos)),
                            Expanded(
                              child: Directionality(
                                textDirection: TextDirection.ltr,
                                child: Slider(
                                  max: total.inMilliseconds.toDouble(),
                                  value: pos.inMilliseconds
                                      .clamp(0, total.inMilliseconds)
                                      .toDouble(),
                                  onChanged: (v) => player.seek(
                                      Duration(milliseconds: v.round())),
                                ),
                              ),
                            ),
                            Text(_format(total)),
                          ]);
                    },
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    textDirection: TextDirection.ltr,
                    children: [
                      IconButton(
                          icon: const Icon(Icons.skip_previous_rounded),
                          onPressed: player.seekToPrevious),
                      StreamBuilder(
                        stream: player.playerStateStream,
                        builder: (context, snapshot) {
                          final playing = snapshot.data?.playing ?? false;
                          return IconButton.filled(
                            iconSize: 34,
                            style: IconButton.styleFrom(
                                backgroundColor: const Color(0xFFE8C77A),
                                foregroundColor: Colors.black),
                            icon: Icon(playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded),
                            onPressed: playing ? player.pause : player.play,
                          );
                        },
                      ),
                      IconButton(
                          icon: const Icon(Icons.skip_next_rounded),
                          onPressed: player.seekToNext),
                      IconButton(
                          icon: const Icon(Icons.stop_rounded),
                          onPressed: player.stop),
                    ],
                  ),
                  // مستوى الصوت
                  StreamBuilder(
                    stream: player.volumeStream,
                    builder: (context, snapshot) => Row(
                      textDirection: TextDirection.ltr,
                      children: [
                        const Icon(Icons.volume_down_rounded, size: 20),
                        Expanded(
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Slider(
                              value: (snapshot.data ?? 1).clamp(0.0, 1.0),
                              onChanged: player.setVolume,
                            ),
                          ),
                        ),
                        const Icon(Icons.volume_up_rounded, size: 20),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }
}
