// الورد اليومي (خطة الختمة).
import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';

import 'mushaf_data.dart';

class WirdPage extends StatefulWidget {
  const WirdPage({super.key, required this.onRead});
  final Future<void> Function(int page) onRead;

  @override
  State<WirdPage> createState() => _WirdPageState();
}

class _WirdPageState extends State<WirdPage> {
  SharedPreferences? _prefs;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _prefs = p);
    });
  }

  Future<void> _save(Khatma k) async {
    await k.save(_prefs!);
    if (mounted) setState(() {});
  }

  Future<void> _stop() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إلغاء الختمة الحالية؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('رجوع')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('إلغاء الختمة')),
        ],
      ),
    );
    if (yes != true) return;
    await _prefs!.remove('khatma');
    if (mounted) setState(() {});
  }

  String _place(int page) {
    final first = quran.getPageData(page).first;
    return 'سورة ${quran.getSurahNameArabic(first['surah'] as int)}'
        ' • آية ${first['start']}';
  }

  @override
  Widget build(BuildContext context) {
    final prefs = _prefs;
    final plan = prefs == null ? null : Khatma.load(prefs);
    return Scaffold(
      appBar: AppBar(title: const Text('الورد اليومي')),
      body: prefs == null
          ? const SizedBox()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: plan == null || plan.complete
                  ? _choose(plan)
                  : _today(plan),
            ),
    );
  }

  List<Widget> _choose(Khatma? done) => [
        if (done != null)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text('تقبل الله، أتممت الختمة. ابدأ ختمة جديدة',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 18)),
            ),
          ),
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text('في كم يوم تختم القرآن؟',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        ),
        for (final days in const [7, 10, 15, 20, 30, 60, 120, 240])
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(child: Text('$days')),
              title: Text(days <= 10 ? '$days أيام' : '$days يوماً'),
              subtitle: Text('${(totalPages / days).ceil()} صفحة يومياً'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => _save(
                  Khatma(days: days, next: 1, start: DateTime.now())),
            ),
          ),
      ];

  List<Widget> _today(Khatma k) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final done = k.doneToday(now);
    final late = k.late(now);
    const gold = Color(0xFFE8C77A);
    return [
      Center(
        child: SizedBox(
          width: 150,
          height: 150,
          child: Stack(fit: StackFit.expand, children: [
            CircularProgressIndicator(
              value: k.progress,
              strokeWidth: 12,
              strokeCap: StrokeCap.round,
              backgroundColor: scheme.primary.withValues(alpha: 0.15),
            ),
            Center(
              child: Text('${(k.progress * 100).floor()}%',
                  style: const TextStyle(
                      fontSize: 32, fontWeight: FontWeight.bold)),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      Text('باقي ${k.remainingDays} ورد • ${k.perDay} صفحة يومياً',
          textAlign: TextAlign.center),
      if (late > 0)
        Text('متأخر عن الخطة بـ $late ورد',
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.error)),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(colors: [
            scheme.primary,
            Color.lerp(scheme.primary, Colors.black, 0.55)!,
          ]),
        ),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: Colors.white),
          child: Column(children: [
            Text(done ? 'أتممت ورد اليوم، والتالي' : 'ورد اليوم',
                style: const TextStyle(color: gold, fontSize: 18)),
            const SizedBox(height: 6),
            Text('من صفحة ${k.from} إلى ${k.to}',
                style: const TextStyle(
                    fontSize: 24, fontWeight: FontWeight.bold)),
            Text(_place(k.from)),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      FilledButton.icon(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
        icon: const Icon(Icons.menu_book),
        label: const Text('اقرأ الآن'),
        onPressed: () => widget.onRead(k.from),
      ),
      const SizedBox(height: 8),
      FilledButton.tonalIcon(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
        icon: const Icon(Icons.check_circle_outline),
        label: const Text('أتممت هذا الورد'),
        onPressed: () => _save(k.markDone(now)),
      ),
      TextButton(onPressed: _stop, child: const Text('إلغاء الختمة')),
    ];
  }
}
