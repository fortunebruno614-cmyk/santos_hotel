import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/common.dart';
import '../../models/booking.dart';

class BookingCard extends StatelessWidget {
  const BookingCard({
    super.key,
    required this.booking,
    required this.currency,
    required this.displayCurrency,
    required this.onTap,
    this.image,
  });

  final BookingSummaryLite booking;
  final String currency;
  final String displayCurrency;
  final VoidCallback onTap;
  final String? image;

  bool get _upcoming =>
      DateTime.tryParse(booking.checkOut)?.isBefore(Dates.today()) == false;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.colors.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: context.colors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _upcoming
                          ? Icons.calendar_month_outlined
                          : Icons.history_rounded,
                      color: context.colors.primary,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          booking.bookingReference,
                          style: context.text.titleSmall?.copyWith(
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${Dates.display(booking.checkIn)} → ${Dates.display(booking.checkOut)}',
                          style: context.text.bodySmall,
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: context.colors.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  StatusChip(
                    status: booking.bookingStatus,
                    compact: true,
                    kind: 'booking',
                  ),
                  const SizedBox(width: 6),
                  StatusChip(
                    status: booking.paymentStatus,
                    compact: true,
                    kind: 'payment',
                  ),
                  const Spacer(),
                  Text(
                    Money.format(
                      booking.total,
                      currency: currency,
                      display: displayCurrency,
                    ),
                    style: context.text.titleSmall?.copyWith(
                      color: context.colors.primary,
                    ),
                  ),
                ],
              ),
              if (_upcoming && booking.bookingStatus != 'CANCELLED') ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 14,
                      color: AppColors.gold,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        booking.paymentStatus == 'PAID'
                            ? 'Your room is confirmed. We look forward to welcoming you.'
                            : 'Payment is still due on this reservation.',
                        style: context.text.bodySmall,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
