import 'package:flutter/material.dart';

import 'settings.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('المدينة'),
        DropdownButton<String>(
          isExpanded: true,
          value: settings.city.name,
          items: [
            for (final c in cities)
              DropdownMenuItem(value: c.name, child: Text(c.name)),
          ],
          onChanged: (name) => settings.setCity(name!),
        ),
        const SizedBox(height: 24),
        const Text('المظهر'),
        const SizedBox(height: 8),
        SegmentedButton<ThemeMode>(
          segments: const [
            ButtonSegment(value: ThemeMode.system, label: Text('تلقائي')),
            ButtonSegment(value: ThemeMode.light, label: Text('فاتح')),
            ButtonSegment(value: ThemeMode.dark, label: Text('داكن')),
          ],
          selected: {settings.themeMode},
          onSelectionChanged: (s) => settings.setThemeMode(s.first),
        ),
        const SizedBox(height: 24),
        const Text('اللون'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          children: [
            for (var i = 0; i < themeColors.length; i++)
              InkWell(
                onTap: () => settings.setColor(i),
                customBorder: const CircleBorder(),
                child: CircleAvatar(
                  backgroundColor: themeColors[i],
                  child: settings.color == themeColors[i]
                      ? const Icon(Icons.check, color: Colors.white)
                      : null,
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),
        const Card(
          child: ListTile(title: Text('صوت المؤذن'), trailing: Text('قريباً')),
        ),
      ],
    );
  }
}
