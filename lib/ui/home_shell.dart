import 'package:flutter/material.dart';

import 'screens/calendar_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/more_screen.dart';
import 'screens/mushaf_screen.dart';
import 'screens/stats_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void goTo(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(onOpenMushaf: () => goTo(1)),
      const MushafScreen(),
      const CalendarScreen(),
      const StatsScreen(),
      const MoreScreen(),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 900;
    const dests = [
      (Icons.home_outlined, Icons.home, 'Beranda'),
      (Icons.menu_book_outlined, Icons.menu_book, 'Mushaf'),
      (Icons.calendar_month_outlined, Icons.calendar_month, 'Kalender'),
      (Icons.insights_outlined, Icons.insights, 'Statistik'),
      (Icons.grid_view_outlined, Icons.grid_view, 'Lainnya'),
    ];
    final body = IndexedStack(index: _index, children: pages);
    if (wide) {
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            selectedIndex: _index,
            onDestinationSelected: goTo,
            labelType: NavigationRailLabelType.all,
            destinations: [
              for (final d in dests)
                NavigationRailDestination(
                    icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: Text(d.$3)),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900), child: body),
            ),
          ),
        ]),
      );
    }
    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: goTo,
        destinations: [
          for (final d in dests)
            NavigationDestination(
                icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: d.$3),
        ],
      ),
    );
  }
}
