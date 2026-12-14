import '../../core/widgets/responsive.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_exception.dart';
import '../../core/config/content.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../models/booking.dart';
import '../../providers/app_providers.dart';

class ConfirmationScreen extends ConsumerWidget {
  const ConfirmationScreen({super.key, required this.reference});

  final String reference;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reservation = ref.watch(reservationProvider(reference));
    final displayCurrency = ref.watch(displayCurrencyProvider);
    final auth = ref.watch(authControllerProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your reservation'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.go('/'),
        ),
      ),
      body: PageBody(
        child: reservation.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => ErrorView(
            message: error is ApiException
                ? error.message
                : 'We could not load this reservation.',
            onRetry: () => ref.invalidate(reservationProvider(reference)),
          ),
          data: (envelope) {
            final booking = envelope.booking;
            final cancelled = booking.isCancelled;
            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(reservationProvider(reference));
                await ref.read(reservationProvider(reference).future);
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
                children: [
                  Center(
                    child: Container(
                      width: 66,
                      height: 66,
                      decoration: BoxDecoration(
                        color: cancelled
                            ? context.colors.error.withValues(alpha: 0.1)
                            : AppColors.success.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        cancelled ? Icons.close_rounded : Icons.check_rounded,
                        size: 32,
                        color: cancelled
                            ? context.colors.error
                            : AppColors.success,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    cancelled
                        ? 'Reservation cancelled'
                        : 'Your stay is reserved',
                    textAlign: TextAlign.center,
                    style: context.text.displaySmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    cancelled
                        ? 'This reservation has been cancelled. We hope to welcome you another time.'
                        : booking.isPaid
                        ? AppContent.paymentReceived
                        : 'We have held your rooms. Complete payment below to confirm your stay.',
                    textAlign: TextAlign.center,
                    style: context.text.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: context.colors.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: SelectableText(
                            booking.bookingReference,
                            style: context.text.titleSmall?.copyWith(
                              letterSpacing: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [
                            StatusChip(
                              status: booking.bookingStatus,
                              kind: 'booking',
                            ),
                            StatusChip(
                              status: booking.paymentStatus,
                              kind: 'payment',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: AspectRatio(
                      aspectRatio: 16 / 7,
                      child: AppImage(
                        path: booking.roomImage ?? AppContent.roomImageFallback,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: context.colors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: context.colors.outline),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          booking.roomSummary,
                          style: context.text.titleLarge,
                        ),
                        const SizedBox(height: 10),
                        InfoRow(
                          label: 'Check-in',
                          value:
                              '${Dates.display(booking.checkIn)} · from ${booking.hotel?.checkInTime ?? '15:00'}',
                        ),
                        InfoRow(
                          label: 'Check-out',
                          value:
                              '${Dates.display(booking.checkOut)} · by ${booking.hotel?.checkOutTime ?? '11:00'}',
                        ),
                        InfoRow(
                          label: 'Guests',
                          value:
                              '${booking.adults} adults'
                              '${booking.children > 0 ? ', ${booking.children} children' : ''}',
                        ),
                        InfoRow(label: 'Guest', value: booking.guestName),
                        InfoRow(
                          label: 'Rooms',
                          value: booking.rooms
                              .map((room) => 'Room ${room.roomNumber}')
                              .join(', '),
                        ),
                        if (booking.cancellation.deadline != null)
                          InfoRow(
                            label: 'Free cancellation',
                            value:
                                'Until ${booking.cancellation.deadline!.substring(0, 16).replaceAll('T', ' ')}',
                          ),
                        if (booking.notes != null && booking.notes!.isNotEmpty)
                          InfoRow(label: 'Requests', value: booking.notes!),
                        const Divider(height: 24),
                        ...booking.rooms.map(
                          (room) => InfoRow(
                            label:
                                '${room.roomTypeName} · Room ${room.roomNumber}',
                            value: Money.format(
                              room.roomTotal,
                              currency: booking.currency,
                              display: displayCurrency,
                            ),
                          ),
                        ),
                        if ((double.tryParse(booking.breakdown.discount) ?? 0) >
                            0)
                          InfoRow(
                            label: 'Discount',
                            value:
                                '−${Money.format(booking.breakdown.discount, currency: booking.currency, display: displayCurrency)}',
                            valueColor: AppColors.success,
                          ),
                        InfoRow(
                          label: 'Taxes & fees',
                          value: Money.format(
                            '${(double.tryParse(booking.breakdown.taxes) ?? 0) + (double.tryParse(booking.breakdown.fees) ?? 0)}',
                            currency: booking.currency,
                            display: displayCurrency,
                          ),
                        ),
                        const Divider(height: 24),
                        InfoRow(
                          label: 'Total',
                          value: Money.format(
                            booking.breakdown.total,
                            currency: booking.currency,
                            display: displayCurrency,
                          ),
                          strong: true,
                          valueColor: context.colors.primary,
                        ),
                      ],
                    ),
                  ),
                  if (booking.isPayable) ...[
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () async {
                        await context.push(
                          '/pay/${booking.bookingReference}?bookingId=${booking.id}',
                        );
                        ref.invalidate(reservationProvider(reference));
                      },
                      icon: const Icon(Icons.credit_card_rounded),
                      label: Text(
                        'Pay ${Money.format(booking.breakdown.total, currency: booking.currency, display: displayCurrency)}',
                      ),
                    ),
                  ],
                  if (!cancelled && booking.cancellation.guestAllowed) ...[
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () => _confirmCancel(
                        context,
                        ref,
                        booking,
                        signedIn: auth?.isGuest ?? false,
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.colors.error,
                        side: BorderSide(
                          color: context.colors.error.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Text('Cancel reservation'),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (!cancelled && !booking.isPaid)
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            color: AppColors.warning,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Unpaid reservations hold the rooms for a limited time. Pay now to secure your stay.',
                              style: context.text.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => context.push('/contact'),
                          child: const Text('Contact hotel'),
                        ),
                      ),
                      if (auth?.isGuest ?? false) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => context.go('/bookings'),
                            child: const Text('My bookings'),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (!(auth?.isGuest ?? false)) ...[
                    const SizedBox(height: 14),
                    Text(
                      'This reservation is held against your booking claim on this device. '
                      'Contact the hotel if you would like it linked to a Santo account.',
                      textAlign: TextAlign.center,
                      style: context.text.bodySmall,
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _confirmCancel(
    BuildContext context,
    WidgetRef ref,
    BookingDetail booking, {
    required bool signedIn,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this reservation?'),
        content: Text(
          'This releases ${booking.rooms.length == 1 ? 'your room' : 'your rooms'} '
          'and applies the cancellation policy. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep reservation'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: context.colors.error,
            ),
            child: const Text('Cancel reservation'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref
          .read(bookingRepositoryProvider)
          .cancel(
            bookingId: booking.id,
            reference: booking.bookingReference,
            signedIn: signedIn,
          );
      ref.invalidate(reservationProvider(booking.bookingReference));
      ref.invalidate(myBookingsProvider);
      if (context.mounted) {
        showAppSnack(context, 'Your reservation has been cancelled.');
      }
    } on ApiException catch (error) {
      if (context.mounted) showAppSnack(context, error.message, error: true);
    }
  }
}
