// لوحة الآية المختارة: استماع وتفسير ومعاني.
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:quran/quran.dart' as quran;

import 'audio.dart';
import 'mushaf_data.dart';

Future<void> showAyahSheet(BuildContext context, int surah, int ayah) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AyahSheet(surah, ayah),
    );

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

  /// يبدأ من الآية المختارة ويكمل حتى آخر السورة.
  Future<void> _listen() async {
    final name = 'سورة ${quran.getSurahNameArabic(widget.surah)}';
    try {
      await player.setAudioSources([
        for (var a = widget.ayah; a <= quran.getVerseCount(widget.surah); a++)
          AudioSource.uri(
            Uri.parse(ayahAudioUrl(widget.surah, a)),
            tag: MediaItem(
                id: ayahAudioUrl(widget.surah, a),
                title: '$name - آية $a',
                artist: 'مشاري العفاسي'),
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
            Center(
              child: FilledButton.icon(
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('استماع من هذه الآية'),
                onPressed: _listen,
              ),
            ),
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
        const PlayerBar(),
      ]),
    );
  }
}
