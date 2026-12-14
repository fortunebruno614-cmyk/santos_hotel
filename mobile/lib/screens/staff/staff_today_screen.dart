import '../../core/widgets/responsive.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../providers/app_providers.dart';
import 'staff_widgets.dart';

class StaffTodayScreen extends ConsumerWidget {
  const StaffTodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(staffOverviewProvider);
    final displayCurrency = ref.watch(displayCurrencyProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Today at Santo'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(staffOverviewProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: PageBody(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(staffOverviewProvider);
            await ref.read(staffOverviewProvider.future);
          },
          child: overview.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 80),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Text(error.toString(), textAlign: TextAlign.center),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: () =>
                              ref.invalidate(staffOverviewProvider),
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            data: (data) {
              final hour = DateTime.now().hour;
              final greeting = hour < 12
                  ? 'Good morning'
                  : hour < 17
                  ? 'Good afternoon'
                  : 'Good evening';
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                children: [
                  Text('$greeting, team.', style: context.text.headlineMedium),
                  const SizedBox(height: 3),
                  Text(
                    '${Dates.display(data.today)} · check-in ${data.checkInTime} · check-out ${data.checkOutTime}',
                    style: context.text.bodySmall,
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: AppGradients.forest,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${data.occupancyPercent}%',
                              style: context.text.displayMedium?.copyWith(
                                color: Colors.white,
                                fontSize: 42,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: 7,
                                left: 8,
                              ),
                              child: Text(
                                'occupancy',
                                style: context.text.bodySmall?.copyWith(
                                  color: Colors.white70,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${data.sold} / ${data.sellable}',
                                  style: context.text.titleLarge?.copyWith(
                                    color: AppColors.goldSoft,
                                  ),
                                ),
                                Text(
                                  'rooms sold',
                                  style: context.text.bodySmall?.copyWith(
                                    color: Colors.white60,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            _MiniStat(
                              label: 'Arrivals',
                              value: '${data.arrivals.length}',
                              icon: Icons.login_rounded,
                            ),
                            _MiniStat(
                              label: 'Departures',
                              value: '${data.departures.length}',
                              icon: Icons.logout_rounded,
                            ),
                            _MiniStat(
                              label: 'In house',
                              value: '${data.inHouse.length}',
                              icon: Icons.hotel_rounded,
                            ),
                            _MiniStat(
                              label: 'Cleaning',
                              value: '${data.housekeeping.cleaning}',
                              icon: Icons.cleaning_services_outlined,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _Section(
                    title: 'Arrivals today',
                    count: data.arrivals.length,
                    empty: 'No arrivals scheduled for today.',
                    children: data.arrivals
                        .map(
                          (booking) => DashboardBookingTile(
                            booking: booking,
                            displayCurrency: displayCurrency,
                            onTap: () => _openBooking(context, ref, booking.id),
                          ),
                        )
                        .toList(),
                  ),
                  _Section(
                    title: 'Departures today',
                    count: data.departures.length,
                    empty: 'No departures expected today.',
                    children: data.departures
                        .map(
                          (booking) => DashboardBookingTile(
                            booking: booking,
                            displayCurrency: displayCurrency,
                            onTap: () => _openBooking(context, ref, booking.id),
                          ),
                        )
                        .toList(),
                  ),
                  _Section(
                    title: 'In house',
                    count: data.inHouse.length,
                    empty: 'No guests are in house right now.',
                    children: data.inHouse
                        .map(
                          (booking) => DashboardBookingTile(
                            booking: booking,
                            displayCurrency: displayCurrency,
                            onTap: () => _openBooking(context, ref, booking.id),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              ref.read(staffTabProvider.notifier).set(2),
                          icon: const Icon(
                            Icons.meeting_room_outlined,
                            size: 18,
                          ),
                          label: const Text('Room board'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.go('/'),
                          icon: const Icon(Icons.public_rounded, size: 18),
                          label: const Text('Guest site'),
                        ),
                      ),
                    ],
                  ),
                  if (data.checkedOutToday > 0) ...[
                    const SizedBox(height: 12),
                    Text(
                      '${data.checkedOutToday} reservation(s) checked out today.',
                      style: context.text.bodySmall,
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _openBooking(
    BuildContext context,
    WidgetRef ref,
    String id,
  ) async {
    await context.push('/staff/booking/$id');
    ref.invalidate(staffOverviewProvider);
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppColors.goldSoft, size: 18),
          const SizedBox(height: 5),
          Text(
            value,
            style: context.text.titleLarge?.copyWith(color: Colors.white),
          ),
          Text(
            label,
            style: context.text.bodySmall?.copyWith(
              color: Colors.white60,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.count,
    required this.children,
    required this.empty,
  });

  final String title;
  final int count;
  final List<Widget> children;
  final String empty;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 22, 0, 9),
          child: Row(
            children: [
              Text(title, style: context.text.titleMedium),
              const SizedBox(width: 7),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: context.colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('$count', style: context.text.labelSmall),
              ),
            ],
          ),
        ),
        if (children.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.colors.surfaceContainerHighest.withValues(
                alpha: 0.4,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(empty, style: context.text.bodySmall),
          )
        else
          ...children.map(
            (child) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: child,
            ),
          ),
      ],
    );
  }
}
