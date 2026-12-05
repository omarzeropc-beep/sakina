import 'package:flutter/material.dart';

import 'adhkar.dart';
import 'haptics.dart';

class AdhkarHome extends StatelessWidget {
  const AdhkarHome({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    void push(Widget page) => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    final items = <(String, String, IconData, List<Color>, VoidCallback)>[
      ('أذكار الصباح', 'ورد أول النهار', Icons.wb_sunny_outlined,
          const [Color(0xFFC98212), Color(0xFF6A3D05)],
          () => openTimed(context, morning: true)),
      ('أذكار المساء', 'ورد آخر النهار', Icons.nights_stay_outlined,
          const [Color(0xFF3F3D8F), Color(0xFF15123A)],
          () => openTimed(context, morning: false)),
      ('بعد الصلاة', 'أذكار دبر الصلوات', Icons.mosque_outlined,
          [scheme.primary, Color.lerp(scheme.primary, Colors.black, 0.5)!],
          () => openCategory(context, afterPrayerId)),
      ('حصن المسلم', 'كل الأذكار والأدعية', Icons.shield_outlined,
          const [Color(0xFF1D4E89), Color(0xFF0B2342)],
          () => push(const HisnPage())),
      ('التسبيح والاستغفار', 'عدّاد الذكر', Icons.radio_button_checked,
          const [Color(0xFF6B3FA0), Color(0xFF32194F)],
          () => push(const TasbihPage())),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('الأذكار')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final (title, subtitle, icon, colors, onTap) in items)
            Container(
              height: 112,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: LinearGradient(colors: colors),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(26),
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.white24,
                        child: Icon(icon,
                            size: 32, color: const Color(0xFFE8C77A)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold)),
                            Text(subtitle,
                                style:
                                    const TextStyle(color: Colors.white70)),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_left, color: Colors.white70),
                    ]),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

const tasbihPhrases = [
  'سبحان الله',
  'الحمد لله',
  'الله أكبر',
  'لا إله إلا الله',
  'أستغفر الله',
  'أستغفر الله وأتوب إليه',
  'سبحان الله وبحمده',
  'سبحان الله العظيم',
  'لا حول ولا قوة إلا بالله',
  'اللهم صل وسلم على نبينا محمد',
];

class TasbihPage extends StatefulWidget {
  const TasbihPage({super.key});

  @override
  State<TasbihPage> createState() => _TasbihPageState();
}

class _TasbihPageState extends State<TasbihPage> {
  final _counts = List.filled(tasbihPhrases.length, 0);
  int _selected = 0;
  int _target = 33;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final count = _counts[_selected];
    final inRound = count == 0 ? 0 : (count - 1) % _target + 1;
    return Scaffold(
      appBar: AppBar(title: const Text('التسبيح والاستغفار'), actions: [
        IconButton(
          tooltip: 'تصفير',
          icon: const Icon(Icons.refresh),
          onPressed: () => setState(() => _counts[_selected] = 0),
        ),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < tasbihPhrases.length; i++)
              ChoiceChip(
                label: Text(tasbihPhrases[i]),
                selected: i == _selected,
                onSelected: (_) => setState(() => _selected = i),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Text(tasbihPhrases[_selected],
            textAlign: TextAlign.center,
            style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 28)),
        const SizedBox(height: 16),
        Center(
          child: GestureDetector(
            onTap: () {
              setState(() => _counts[_selected]++);
              haptic(strong: _counts[_selected] % _target == 0);
            },
            child: SizedBox.square(
              dimension: 230,
              child: Stack(fit: StackFit.expand, children: [
                CircularProgressIndicator(
                  value: inRound / _target,
                  strokeWidth: 10,
                  backgroundColor: scheme.primary.withValues(alpha: 0.15),
                ),
                Container(
                  margin: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                      color: scheme.primary, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: Text('$count',
                      style: TextStyle(
                          fontSize: 64,
                          fontWeight: FontWeight.bold,
                          color: scheme.onPrimary)),
                ),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 33, label: Text('٣٣')),
              ButtonSegment(value: 100, label: Text('١٠٠')),
              ButtonSegment(value: 1000, label: Text('١٠٠٠')),
            ],
            selected: {_target},
            onSelectionChanged: (s) => setState(() => _target = s.first),
          ),
        ),
      ]),
    );
  }
}
