import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'adhkar_home.dart';
import 'audio.dart';
import 'calendar.dart';
import 'home.dart';
import 'mushaf.dart';
import 'settings.dart';
import 'settings_page.dart';

const _tabs = <(String, IconData, IconData)>[
  ('الرئيسية', Icons.home_outlined, Icons.home_rounded),
  ('الأذكار', Icons.volunteer_activism_outlined, Icons.volunteer_activism),
  ('الإذاعة', Icons.radio_outlined, Icons.radio),
  ('المصحف', Icons.menu_book_outlined, Icons.menu_book),
  ('التلاوات', Icons.headphones_outlined, Icons.headphones),
  ('التاريخ', Icons.calendar_month_outlined, Icons.calendar_month),
  ('الضبط', Icons.settings_outlined, Icons.settings),
];

class Shell extends StatefulWidget {
  const Shell({super.key, required this.settings});
  final AppSettings settings;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;
  final _visited = <int>{0};
  final _keys = List.generate(_tabs.length, (_) => GlobalKey<NavigatorState>());

  Widget _page(int i) => switch (i) {
        0 => HomePage(settings: widget.settings),
        1 => const AdhkarHome(),
        2 => const RadioPage(),
        3 => const MushafPage(),
        4 => const RecitersPage(),
        5 => const CalendarPage(),
        _ => SettingsPage(settings: widget.settings),
      };

  void _select(int i) {
    if (i == _index) {
      _keys[i].currentState?.popUntil((r) => r.isFirst);
      return;
    }
    setState(() {
      _index = i;
      _visited.add(i);
    });
  }

  Future<void> _back() async {
    final nav = _keys[_index].currentState!;
    if (nav.canPop()) {
      nav.pop();
    } else if (_index != 0) {
      _select(0);
    } else {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        // لكل قسم تنقله الخاص فيبقى الشريط ظاهراً.
        body: IndexedStack(
          index: _index,
          children: [
            for (var i = 0; i < _tabs.length; i++)
              _visited.contains(i)
                  ? Navigator(
                      key: _keys[i],
                      onGenerateRoute: (_) => MaterialPageRoute<void>(
                        builder: (_) => ListenableBuilder(
                          listenable: widget.settings,
                          builder: (_, __) => _page(i),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: _NavBar(index: _index, onSelected: _select),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onSelected});
  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(8, 4, 8, 8),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(28),
          boxShadow: const [
            BoxShadow(
                color: Colors.black26, blurRadius: 12, offset: Offset(0, 4)),
          ],
        ),
        child: Row(children: [
          for (var i = 0; i < _tabs.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == index,
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => onSelected(i),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: i == index ? scheme.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        i == index ? _tabs[i].$3 : _tabs[i].$2,
                        size: 22,
                        color: i == index
                            ? scheme.onPrimary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _tabs[i].$1,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: i == index ? FontWeight.bold : null,
                          color: i == index
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
