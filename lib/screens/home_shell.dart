import 'package:flutter/material.dart';

import '../config/fluva_theme.dart';
import '../controllers/cycle_controller.dart';
import 'calendar_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';
import 'tips_screen.dart';
import 'today_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.controller,
  });

  final CycleController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;

  static const List<String> _titles = [
    'Fluva',
    'Calendario',
    'Consejos',
    'Estadísticas',
  ];

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(controller: widget.controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = FluvaPalette.of(context);
    final phase = widget.controller.snapshot.currentPhase;

    final pages = [
      TodayScreen(
        controller: widget.controller,
        onNavigateToTips: () => setState(() => _currentIndex = 2),
      ),
      CalendarScreen(controller: widget.controller),
      TipsScreen(controller: widget.controller),
      StatsScreen(controller: widget.controller),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Flexible(
              child: Text(
                _titles[_currentIndex],
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (_currentIndex == 0 &&
                widget.controller.snapshot.hasCycleData) ...[
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: palette.phaseBackground(phase),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  phase.shortTitle,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: palette.phaseAccent(phase),
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Ajustes',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.spa_outlined),
            selectedIcon: Icon(Icons.spa_rounded),
            label: 'Hoy',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Calendario',
          ),
          NavigationDestination(
            icon: Icon(Icons.lightbulb_outline_rounded),
            selectedIcon: Icon(Icons.lightbulb_rounded),
            label: 'Consejos',
          ),
          NavigationDestination(
            icon: Icon(Icons.query_stats_rounded),
            selectedIcon: Icon(Icons.query_stats_rounded),
            label: 'Estadísticas',
          ),
        ],
      ),
    );
  }
}
