import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import 'coop_plan_screen.dart';
import 'dashboard_screen.dart';
import 'eggs_screen.dart';
import 'herd_screen.dart';
import 'more_screen.dart';

/// Adaptive root shell:
/// - Phones (< 760dp): thumb-friendly bottom Material 3 NavigationBar
/// - Tablets (>= 760dp): extended NavigationRail on the left + two-pane detail views
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.store});

  final AppStore store;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _goTo(int next) {
    if (next >= 0 && next < 5) {
      setState(() => _index = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final isWide = MediaQuery.sizeOf(context).width >= 760;
    final dueCount = store.dueMaintenanceTasks.length;

    final pages = [
      DashboardScreen(store: store, onNavigateTab: _goTo),
      HerdScreen(store: store),
      EggsScreen(store: store),
      CoopPlanScreen(store: store),
      MoreScreen(store: store),
    ];

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: _goTo,
              extended: MediaQuery.sizeOf(context).width >= 1000,
              labelType: MediaQuery.sizeOf(context).width >= 1000
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  children: [
                    Icon(
                      Icons.egg_alt,
                      size: 32,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Chicken\nManager',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              destinations: [
                const NavigationRailDestination(
                  icon: Icon(Icons.today_outlined),
                  selectedIcon: Icon(Icons.today),
                  label: Text('Heute'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.pets_outlined),
                  selectedIcon: Icon(Icons.pets),
                  label: Text('Herde'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.egg_outlined),
                  selectedIcon: Icon(Icons.egg),
                  label: Text('Eier'),
                ),
                NavigationRailDestination(
                  icon: Badge(
                    isLabelVisible: dueCount > 0,
                    label: Text('$dueCount'),
                    child: const Icon(Icons.cleaning_services_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: dueCount > 0,
                    label: Text('$dueCount'),
                    child: const Icon(Icons.cleaning_services),
                  ),
                  label: const Text('Stall & Vorrat'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.apps_outlined),
                  selectedIcon: Icon(Icons.apps),
                  label: Text('Mehr'),
                ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: IndexedStack(index: _index, children: pages),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goTo,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today),
            label: 'Heute',
          ),
          const NavigationDestination(
            icon: Icon(Icons.pets_outlined),
            selectedIcon: Icon(Icons.pets),
            label: 'Herde',
          ),
          const NavigationDestination(
            icon: Icon(Icons.egg_outlined),
            selectedIcon: Icon(Icons.egg),
            label: 'Eier',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: dueCount > 0,
              label: Text('$dueCount'),
              child: const Icon(Icons.cleaning_services_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: dueCount > 0,
              label: Text('$dueCount'),
              child: const Icon(Icons.cleaning_services),
            ),
            label: 'Stall',
          ),
          const NavigationDestination(
            icon: Icon(Icons.apps_outlined),
            selectedIcon: Icon(Icons.apps),
            label: 'Mehr',
          ),
        ],
      ),
    );
  }
}
