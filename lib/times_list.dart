import 'package:flutter/material.dart';

import 'prayers.dart';

const _icons = {
  'الفجر': Icons.nights_stay_outlined,
  'الشروق': Icons.wb_twilight,
  'الظهر': Icons.wb_sunny,
  'العصر': Icons.wb_sunny_outlined,
  'المغرب': Icons.brightness_4_outlined,
  'العشاء': Icons.dark_mode_outlined,
};

/// صفوف المواقيت: القادمة مميزة والماضية باهتة.
class TimesList extends StatelessWidget {
  const TimesList(
      {super.key,
      required this.prayers,
      required this.next,
      this.horizontal = false});
  final List<Prayer> prayers;
  final Prayer next;
  final bool horizontal;

  Widget _horizontal(ColorScheme scheme, DateTime now) => Row(children: [
        for (final p in prayers)
          Expanded(
            child: Builder(builder: (context) {
              final active = p.time == next.time;
              final color = active ? scheme.onPrimary : scheme.onSurface;
              return Opacity(
                opacity: !active && p.time.isBefore(now) ? 0.5 : 1,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 3, vertical: 10),
                  decoration: BoxDecoration(
                    color:
                        active ? scheme.primary : scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Column(children: [
                    Icon(_icons[p.name],
                        size: 22, color: active ? color : scheme.primary),
                    const SizedBox(height: 6),
                    FittedBox(
                      child: Text(p.name,
                          style: TextStyle(
                              color: color, fontWeight: FontWeight.bold)),
                    ),
                    FittedBox(
                      child: Text(formatTime(p.time),
                          style: TextStyle(color: color, fontSize: 13)),
                    ),
                  ]),
                ),
              );
            }),
          ),
      ]);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    if (horizontal) return _horizontal(scheme, now);
    return Column(children: [
      for (final p in prayers)
        Builder(builder: (context) {
          final active = p.time == next.time;
          final color = active ? scheme.onPrimary : scheme.onSurface;
          return Opacity(
            opacity: !active && p.time.isBefore(now) ? 0.5 : 1,
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: active ? scheme.primary : scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(children: [
                Icon(_icons[p.name], color: active ? color : scheme.primary),
                const SizedBox(width: 14),
                Text(p.name,
                    style: TextStyle(
                        color: color,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                const Spacer(),
                Text(formatTime(p.time),
                    style: TextStyle(
                        color: color,
                        fontSize: 18,
                        fontFeatures: const [FontFeature.tabularFigures()])),
              ]),
            ),
          );
        }),
    ]);
  }
}
