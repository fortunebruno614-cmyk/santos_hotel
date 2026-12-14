import '../../core/widgets/responsive.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/dates.dart';
import '../../core/widgets/common.dart';
import '../../providers/app_providers.dart';
import 'booking_card.dart';

class BookingsScreen extends ConsumerStatefulWidget {
  const BookingsScreen({super.key});

  @override
  ConsumerState<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends ConsumerState<BookingsScreen> {
  String _tab = 'upcoming';

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider).value;
    final bookings = ref.watch(myBookingsProvider);
    final displayCurrency = ref.watch(displayCurrencyProvider);
    final hotelCurrency =
        ref.watch(catalogProvider).value?.hotel.currency ?? 'NGN';

    return Scaffold(
      appBar: AppBar(
        title: const Text('My bookings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/account'),
        ),
        actions: [
          if (auth?.isGuest ?? false)
            IconButton(
              tooltip: 'Book a stay',
              onPressed: () => context.go('/rooms'),
              icon: const Icon(Icons.add_rounded),
            ),
        ],
      ),
      body: PageBody(
        child: auth == null
            ? EmptyState(
                icon: Icons.lock_outline_rounded,
                title: 'Sign in to see your stays',
                message: 'Your reservations are kept safely with your Santo account.',
                actionLabel: 'Sign in',
                onAction: () => context.push('/login?next=/bookings'),
              )
            : bookings.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => ErrorView(
                  message: error.toString(),
                  onRetry: () => ref.invalidate(myBookingsProvider),
                ),
                data: (list) {
                  final upcoming = list
                      .where(
                        (booking) =>
                            DateTime.tryParse(booking.checkOut)
                                ?.isBefore(Dates.today()) ==
                            false,
                      )
                      .toList();
                  final past = list
                      .where(
                        (booking) =>
                            DateTime.tryParse(booking.checkOut)
                                ?.isBefore(Dates.today()) ==
                            true,
                      )
                      .toList();
                  final shown = _tab == 'upcoming' ? upcoming : past;
                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(myBookingsProvider);
                      await ref.read(myBookingsProvider.future);
                    },
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                      children: [
                        SegmentedButton<String>(
                          segments: [
                            ButtonSegment(
                              value: 'upcoming',
                              label: Text('Upcoming (${upcoming.length})'),
                            ),
                            ButtonSegment(
                              value: 'past',
                              label: Text('Past (${past.length})'),
                            ),
                          ],
                          selected: {_tab},
                          showSelectedIcon: false,
                          onSelectionChanged: (value) =>
                              setState(() => _tab = value.first),
                        ),
                        const SizedBox(height: 18),
                        if (shown.isEmpty)
                          EmptyState(
                            icon: _tab == 'upcoming'
                                ? Icons.wb_sunny_outlined
                                : Icons.history_rounded,
                            title: _tab == 'upcoming'
                                ? 'No upcoming stays yet'
                                : 'No past stays yet',
                            message: _tab == 'upcoming'
                                ? 'Your next Santo moment is waiting to be planned.'
                                : 'Your completed stays will appear here.',
                            actionLabel: _tab == 'upcoming'
                                ? 'Explore rooms'
                                : null,
                            onAction: _tab == 'upcoming'
                                ? () => context.go('/rooms')
                                : null,
                          )
                        else
                          ...shown.map(
                            (booking) => Padding(
                              padding: const EdgeInsets.only(bottom: 11),
                              child: BookingCard(
                                booking: booking,
                                currency: hotelCurrency,
                                displayCurrency: displayCurrency,
                                onTap: () => context.push(
                                  '/booking/${booking.bookingReference}',
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
