import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/responsive.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _destinations = [
    (icon: Icons.home_outlined, selected: Icons.home_rounded, label: 'Home'),
    (icon: Icons.bed_outlined, selected: Icons.bed_rounded, label: 'Rooms'),
    (
      icon: Icons.local_offer_outlined,
      selected: Icons.local_offer_rounded,
      label: 'Offers',
    ),
    (
      icon: Icons.person_outline_rounded,
      selected: Icons.person_rounded,
      label: 'My Santo',
    ),
  ];

  void _select(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: navigationShell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && navigationShell.currentIndex != 0) {
          navigationShell.goBranch(0);
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= AppBreakpoints.wide;
          if (!wide) {
            return Scaffold(
              body: navigationShell,
              bottomNavigationBar: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: context.colors.outline),
                  ),
                ),
                child: NavigationBar(
                  selectedIndex: navigationShell.currentIndex,
                  onDestinationSelected: _select,
                  destinations: [
                    for (final item in _destinations)
                      NavigationDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.selected),
                        label: item.label,
                      ),
                  ],
                ),
              ),
            );
          }

          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: navigationShell.currentIndex,
                  onDestinationSelected: _select,
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: context.colors.surface,
                  indicatorColor: context.colors.primary.withValues(
                    alpha: 0.12,
                  ),
                  leading: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: BrandMark(compact: true, showHotel: false),
                  ),
                  destinations: [
                    for (final item in _destinations)
                      NavigationRailDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(
                          item.selected,
                          color: context.colors.primary,
                        ),
                        label: Text(item.label),
                      ),
                  ],
                ),
                VerticalDivider(width: 1, color: context.colors.outline),
                Expanded(child: navigationShell),
              ],
            ),
          );
        },
      ),
    );
  }
}
