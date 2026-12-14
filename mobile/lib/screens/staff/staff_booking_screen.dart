import '../../core/widgets/responsive.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/loading_button.dart';
import '../../models/booking.dart';
import '../../providers/app_providers.dart';

class StaffBookingScreen extends ConsumerStatefulWidget {
  const StaffBookingScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  ConsumerState<StaffBookingScreen> createState() => _StaffBookingScreenState();
}

class _StaffBookingScreenState extends ConsumerState<StaffBookingScreen> {
  BookingDetail? _booking;
  bool _loading = true;
  bool _action = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final booking = await ref
          .read(staffRepositoryProvider)
          .booking(widget.bookingId);
      if (!mounted) return;
      setState(() {
        _booking = booking;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _transition(String to, {String? note}) async {
    setState(() => _action = true);
    try {
      await ref
          .read(staffRepositoryProvider)
          .transition(widget.bookingId, to, note: note);
      ref.invalidate(staffOverviewProvider);
      ref.invalidate(staffRoomsProvider);
      await _load();
      if (mounted) {
        showAppSnack(
          context,
          'Reservation is now ${StatusChip(status: to).label.toLowerCase()}.',
        );
      }
    } on ApiException catch (error) {
      if (mounted) showAppSnack(context, error.message, error: true);
    } finally {
      if (mounted) setState(() => _action = false);
    }
  }

  Future<void> _recordDeskPayment() async {
    final booking = _booking;
    if (booking == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Record a desk payment?'),
        content: Text(
          'This records the full outstanding amount '
          '${Money.format(booking.breakdown.total, currency: booking.currency)} '
          'as paid and confirms the reservation. Only do this when payment has been received.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Record payment'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _action = true);
    try {
      await ref.read(staffRepositoryProvider).recordDeskPayment(booking.id);
      await _load();
      if (mounted) showAppSnack(context, 'Desk payment recorded.');
    } on ApiException catch (error) {
      if (mounted) showAppSnack(context, error.message, error: true);
    } finally {
      if (mounted) setState(() => _action = false);
    }
  }

  Future<void> _refund(PaymentRecord payment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Refund this payment?'),
        content: Text(
          'The remaining balance of '
          '${Money.format(payment.amount, currency: payment.currency)} '
          '(less anything already refunded) will be returned to the guest through the provider. '
          'This action is recorded in the audit trail.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Refund'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _action = true);
    try {
      await ref.read(staffRepositoryProvider).refundPayment(payment.id);
      await _load();
      if (mounted) showAppSnack(context, 'Refund processed.');
    } on ApiException catch (error) {
      if (mounted) showAppSnack(context, error.message, error: true);
    } finally {
      if (mounted) setState(() => _action = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = _booking;
    return Scaffold(
      appBar: AppBar(
        title: Text(booking?.bookingReference ?? 'Reservation'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: PageBody(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? ErrorView(message: _error!, onRetry: _load)
            : booking == null
            ? const EmptyState(
                icon: Icons.search_off_rounded,
                title: 'Reservation not found',
                message: 'It may have been removed or moved to another hotel.',
              )
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                  children: [
                    Row(
                      children: [
                        StatusChip(
                          status: booking.bookingStatus,
                          kind: 'booking',
                        ),
                        const SizedBox(width: 6),
                        StatusChip(
                          status: booking.paymentStatus,
                          kind: 'payment',
                        ),
                        const Spacer(),
                        Text(
                          Money.format(
                            booking.breakdown.total,
                            currency: booking.currency,
                            display: ref.watch(displayCurrencyProvider),
                          ),
                          style: context.text.headlineSmall?.copyWith(
                            color: context.colors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (booking.roomImage != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: AspectRatio(
                          aspectRatio: 16 / 6.5,
                          child: AppImage(path: booking.roomImage!),
                        ),
                      ),
                    const SizedBox(height: 16),
                    _Card(
                      title: 'Guest',
                      child: Column(
                        children: [
                          InfoRow(label: 'Name', value: booking.guestName),
                          if (booking.guest.email != null)
                            _ContactRow(
                              icon: Icons.mail_outline_rounded,
                              label: booking.guest.email!,
                              onTap: () => launchUrl(
                                Uri(
                                  scheme: 'mailto',
                                  path: booking.guest.email,
                                ),
                              ),
                            ),
                          if (booking.guest.phone != null)
                            _ContactRow(
                              icon: Icons.phone_outlined,
                              label: booking.guest.phone!,
                              onTap: () => launchUrl(
                                Uri(scheme: 'tel', path: booking.guest.phone),
                              ),
                            ),
                          if (booking.guest.idNumber != null)
                            InfoRow(
                              label: booking.guest.idType ?? 'ID',
                              value: booking.guest.idNumber!,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _Card(
                      title: 'Stay',
                      child: Column(
                        children: [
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
                          InfoRow(label: 'Nights', value: '${booking.nights}'),
                          InfoRow(
                            label: 'Party',
                            value:
                                '${booking.adults} adults'
                                '${booking.children > 0 ? ', ${booking.children} children' : ''}',
                          ),
                          InfoRow(
                            label: 'Rooms',
                            value: booking.rooms
                                .map(
                                  (room) =>
                                      '${room.roomNumber} · ${room.roomTypeName}',
                                )
                                .join(', '),
                          ),
                          if (booking.notes != null &&
                              booking.notes!.isNotEmpty)
                            InfoRow(label: 'Requests', value: booking.notes!),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _Card(
                      title: 'Charges',
                      child: Column(
                        children: [
                          ...booking.rooms.map(
                            (room) => InfoRow(
                              label:
                                  '${room.roomTypeName} · Room ${room.roomNumber}',
                              value: Money.format(
                                room.roomTotal,
                                currency: booking.currency,
                              ),
                            ),
                          ),
                          if ((double.tryParse(booking.breakdown.discount) ??
                                  0) >
                              0)
                            InfoRow(
                              label:
                                  'Discount${booking.promotionCode != null ? ' (${booking.promotionCode})' : ''}',
                              value:
                                  '−${Money.format(booking.breakdown.discount, currency: booking.currency)}',
                              valueColor: AppColors.success,
                            ),
                          InfoRow(
                            label: 'Taxes',
                            value: Money.format(
                              booking.breakdown.taxes,
                              currency: booking.currency,
                            ),
                          ),
                          InfoRow(
                            label: 'Fees',
                            value: Money.format(
                              booking.breakdown.fees,
                              currency: booking.currency,
                            ),
                          ),
                          const Divider(height: 20),
                          InfoRow(
                            label: 'Total',
                            value: Money.format(
                              booking.breakdown.total,
                              currency: booking.currency,
                            ),
                            strong: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _Card(
                      title: 'Actions',
                      child: Column(
                        children: [
                          if (booking.allowedTransitions.isNotEmpty)
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: booking.allowedTransitions
                                  .map(
                                    (status) => OutlinedButton(
                                      onPressed: _action
                                          ? null
                                          : () => _confirmTransition(
                                              booking,
                                              status,
                                            ),
                                      child: Text(_transitionLabel(status)),
                                    ),
                                  )
                                  .toList(),
                            )
                          else
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'No status changes are permitted for this reservation right now.',
                                style: context.text.bodySmall,
                              ),
                            ),
                          if (booking.isPayable) ...[
                            const SizedBox(height: 12),
                            LoadingButton(
                              label: 'Record desk payment',
                              icon: Icons.point_of_sale_rounded,
                              outlined: true,
                              loading: _action,
                              onPressed: _recordDeskPayment,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (booking.payments.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _Card(
                        title: 'Payments',
                        child: Column(
                          children: booking.payments
                              .map(
                                (payment) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: context
                                          .colors
                                          .surfaceContainerHighest
                                          .withValues(alpha: 0.4),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '${payment.provider} · ${payment.status}',
                                                style: context.text.titleSmall,
                                              ),
                                            ),
                                            Text(
                                              Money.format(
                                                payment.amount,
                                                currency: payment.currency,
                                              ),
                                              style: context.text.titleSmall
                                                  ?.copyWith(
                                                    color:
                                                        context.colors.primary,
                                                  ),
                                            ),
                                          ],
                                        ),
                                        if (payment.providerReference != null)
                                          Align(
                                            alignment: Alignment.centerLeft,
                                            child: Text(
                                              payment.providerReference!,
                                              style: context.text.bodySmall
                                                  ?.copyWith(fontSize: 10),
                                            ),
                                          ),
                                        if ((payment.status == 'PAID' ||
                                                payment.status ==
                                                    'PARTIALLY_REFUNDED') &&
                                            double.tryParse(
                                                  payment.refundedAmount,
                                                ) !=
                                                double.tryParse(payment.amount))
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: TextButton(
                                              onPressed: _action
                                                  ? null
                                                  : () => _refund(payment),
                                              child: const Text('Refund'),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ],
                    if (booking.activity.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _Card(
                        title: 'Activity',
                        child: Column(
                          children: booking.activity
                              .take(8)
                              .map(
                                (entry) => Padding(
                                  padding: const EdgeInsets.only(bottom: 7),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.history_rounded,
                                        size: 15,
                                        color: AppColors.gold,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          entry.action
                                              .replaceAll('_', ' ')
                                              .toLowerCase(),
                                          style: context.text.bodySmall,
                                        ),
                                      ),
                                      Text(
                                        entry.createdAt.length >= 16
                                            ? entry.createdAt
                                                  .substring(0, 16)
                                                  .replaceAll('T', ' ')
                                            : entry.createdAt,
                                        style: context.text.bodySmall?.copyWith(
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }

  String _transitionLabel(String status) {
    switch (status) {
      case 'CONFIRMED':
        return 'Confirm';
      case 'CHECKED_IN':
        return 'Check in';
      case 'CHECKED_OUT':
        return 'Check out';
      case 'CANCELLED':
        return 'Cancel reservation';
      case 'NO_SHOW':
        return 'No-show';
      default:
        return StatusChip(status: status).label;
    }
  }

  Future<void> _confirmTransition(BookingDetail booking, String status) async {
    final label = _transitionLabel(status).toLowerCase();
    final note = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${_transitionLabel(status)}?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This will mark reservation ${booking.bookingReference} as $label.',
            ),
            if (status == 'CANCELLED') ...[
              const SizedBox(height: 8),
              Text(
                'The cancellation policy and any refund rules will be applied.',
                style: context.text.bodySmall,
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: note,
              maxLength: 200,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: status == 'CANCELLED'
                ? FilledButton.styleFrom(backgroundColor: context.colors.error)
                : null,
            child: Text(_transitionLabel(status)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _transition(status, note: note.text);
    }
    note.dispose();
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: context.colors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: context.text.titleMedium),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 17, color: context.colors.primary),
            const SizedBox(width: 8),
            Expanded(child: Text(label, style: context.text.bodyMedium)),
            const Icon(Icons.open_in_new_rounded, size: 14),
          ],
        ),
      ),
    );
  }
}
