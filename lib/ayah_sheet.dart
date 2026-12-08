// لوحة الآية المختارة: استماع وتفسير ومعاني.
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';

import 'audio.dart';
import 'mushaf_data.dart';

Future<void> showAyahSheet(BuildContext context, int surah, int ayah) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AyahSheet(surah, ayah),
    );

bool isAyahAudio(SequenceState? state) =>
    (state?.currentSource?.tag as MediaItem?)?.extras?['ayah'] == true;

Future<void> stopAyahAudio() async {
  await player.stop();
  await player.clearAudioSources();
}

class _AyahSheet extends StatefulWidget {
  const _AyahSheet(this.surah, this.ayah);
  final int surah;
  final int ayah;

  @override
  State<_AyahSheet> createState() => _AyahSheetState();
}

class _AyahSheetState extends State<_AyahSheet> {
  TafsirSource _source = TafsirSource.muyassar;
  late Future<String> _text = _load();

  Future<String> _load() => loadTafsir(_source, widget.surah, widget.ayah);

  int _reciter = 0;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final i = ayahReciters
          .indexWhere((r) => r.$1 == p.getString('ayah_reciter'));
      if (mounted && i >= 0) setState(() => _reciter = i);
    });
  }

  /// يبدأ من الآية المختارة ويكمل حتى آخر السورة.
  Future<void> _listen() async {
    final (folder, reciter) = ayahReciters[_reciter];
    final name = 'سورة ${quran.getSurahNameArabic(widget.surah)}';
    try {
      await player.setAudioSources([
        for (var a = widget.ayah; a <= quran.getVerseCount(widget.surah); a++)
          AudioSource.uri(
            Uri.parse(ayahAudioUrl(folder, widget.surah, a)),
            tag: MediaItem(
                id: ayahAudioUrl(folder, widget.surah, a),
                title: '$name - آية $a',
                artist: reciter,
                extras: const {'ayah': true}),
          ),
      ]);
      player.play();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تعذر التشغيل، تأكد من الإنترنت')));
      }
    }
  }

  Future<void> _pick(int i) async {
    setState(() => _reciter = i);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ayah_reciter', ayahReciters[i].$1);
    if (isAyahAudio(player.sequenceState) && player.playing) await _listen();
  }

  /// مشغل الآيات: القارئ وأزرار التحكم.
  Widget _player(ColorScheme scheme) => Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Column(children: [
            DropdownButton<int>(
              isExpanded: true,
              value: _reciter,
              items: [
                for (var i = 0; i < ayahReciters.length; i++)
                  DropdownMenuItem(
                      value: i, child: Text('القارئ: ${ayahReciters[i].$2}')),
              ],
              onChanged: (i) => _pick(i!),
            ),
            StreamBuilder(
              stream: player.sequenceStateStream,
              builder: (context, state) {
                final mine = isAyahAudio(state.data);
                final title =
                    (state.data?.currentSource?.tag as MediaItem?)?.title;
                return Column(children: [
                  if (mine)
                    Text(title ?? '',
                        style: TextStyle(color: scheme.primary)),
                  Row(
                    textDirection: TextDirection.ltr,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                          tooltip: 'الآية السابقة',
                          icon: const Icon(Icons.skip_previous_rounded),
                          onPressed: mine ? player.seekToPrevious : null),
                      StreamBuilder(
                        stream: player.playerStateStream,
                        builder: (context, snapshot) {
                          final playing =
                              mine && (snapshot.data?.playing ?? false);
                          return IconButton.filled(
                            tooltip: 'استماع',
                            iconSize: 34,
                            icon: Icon(playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded),
                            onPressed: playing
                                ? player.pause
                                : mine
                                    ? player.play
                                    : _listen,
                          );
                        },
                      ),
                      IconButton(
                          tooltip: 'الآية التالية',
                          icon: const Icon(Icons.skip_next_rounded),
                          onPressed: mine ? player.seekToNext : null),
                      IconButton(
                          tooltip: 'إيقاف',
                          icon: const Icon(Icons.stop_rounded),
                          onPressed: mine ? stopAyahAudio : null),
                    ],
                  ),
                ]);
              },
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: Column(children: [
        Text(
            'سورة ${quran.getSurahNameArabic(widget.surah)} - آية ${widget.ayah}',
            style: TextStyle(
                color: scheme.primary,
                fontSize: 18,
                fontWeight: FontWeight.bold)),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Text(quran.getVerse(widget.surah, widget.ayah),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontFamily: 'AmiriQuran', fontSize: 22, height: 2.1)),
            const SizedBox(height: 8),
            _player(scheme),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                for (final s in TafsirSource.values)
                  ChoiceChip(
                    label: Text(tafsirNames[s]!),
                    selected: s == _source,
                    onSelected: (_) => setState(() {
                      _source = s;
                      _text = _load();
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            FutureBuilder(
              key: ValueKey(_source),
              future: _text,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: () => setState(() => _text = _load()),
                      child: const Text('تعذر التحميل، أعد المحاولة'),
                    ),
                  );
                }
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final text = snapshot.data!;
                return SelectableText(
                  text.isEmpty ? 'لا توجد مادة لهذه الآية في هذا الكتاب' : text,
                  textAlign: TextAlign.justify,
                  style: const TextStyle(fontSize: 17, height: 1.9),
                );
              },
            ),
          ]),
        ),
      ]),
    );
  }
}
