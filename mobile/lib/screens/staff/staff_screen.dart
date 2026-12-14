import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/loading_button.dart';
import '../../core/widgets/responsive.dart';
import '../../models/user.dart';
import '../../providers/app_providers.dart';
import '../auth/login_screen.dart';
import 'staff_bookings_screen.dart';
import 'staff_more_screen.dart';
import 'staff_payments_screen.dart';
import 'staff_rooms_screen.dart';
import 'staff_today_screen.dart';

class StaffScreen extends ConsumerWidget {
  const StaffScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    return auth.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: const Text('Staff portal')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(error.toString(), textAlign: TextAlign.center),
              const SizedBox(height: 14),
              LoadingButton(
                label: 'Retry',
                expand: false,
                onPressed: () =>
                    ref.read(authControllerProvider.notifier).refresh(),
              ),
            ],
          ),
        ),
      ),
      data: (user) {
        if (user == null || !user.isStaff) {
          return const LoginScreen(staff: true);
        }
        return StaffHomeScreen(user: user);
      },
    );
  }
}

class StaffHomeScreen extends ConsumerWidget {
  const StaffHomeScreen({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(staffTabProvider);
    final pages = [
      const StaffTodayScreen(),
      const StaffBookingsScreen(),
      const StaffRoomsScreen(),
      const StaffPaymentsScreen(),
      StaffMoreScreen(user: user),
    ];
    const destinations = [
      (
        icon: Icons.today_outlined,
        selected: Icons.today_rounded,
        label: 'Today',
      ),
      (
        icon: Icons.calendar_month_outlined,
        selected: Icons.calendar_month_rounded,
        label: 'Bookings',
      ),
      (
        icon: Icons.meeting_room_outlined,
        selected: Icons.meeting_room_rounded,
        label: 'Rooms',
      ),
      (
        icon: Icons.payments_outlined,
        selected: Icons.payments_rounded,
        label: 'Payments',
      ),
      (
        icon: Icons.more_horiz_rounded,
        selected: Icons.more_horiz_rounded,
        label: 'More',
      ),
    ];

    void select(int selected) =>
        ref.read(staffTabProvider.notifier).set(selected);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= AppBreakpoints.wide;
        final body = IndexedStack(index: index, children: pages);
        if (!wide) {
          return Scaffold(
            body: body,
            bottomNavigationBar: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: context.colors.outline)),
              ),
              child: NavigationBar(
                selectedIndex: index,
                onDestinationSelected: select,
                destinations: [
                  for (final item in destinations)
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
                selectedIndex: index,
                onDestinationSelected: select,
                labelType: NavigationRailLabelType.all,
                backgroundColor: context.colors.surface,
                indicatorColor: context.colors.primary.withValues(alpha: 0.12),
                destinations: [
                  for (final item in destinations)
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
              Expanded(child: body),
            ],
          ),
        );
      },
    );
  }
}
