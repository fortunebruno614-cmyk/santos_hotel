import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/common.dart';
import '../../models/staff.dart';

class DashboardBookingTile extends StatelessWidget {
  const DashboardBookingTile({
    super.key,
    required this.booking,
    required this.displayCurrency,
    required this.onTap,
  });

  final DashboardBooking booking;
  final String displayCurrency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.colors.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      booking.guestName.isEmpty
                          ? booking.bookingReference
                          : booking.guestName,
                      style: context.text.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    booking.roomNumbers.join(', '),
                    style: context.text.labelSmall?.copyWith(
                      letterSpacing: 0.2,
                      color: context.colors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Text(
                    booking.bookingReference,
                    style: context.text.bodySmall?.copyWith(fontSize: 11),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${Dates.short(booking.checkIn)} → ${Dates.short(booking.checkOut)}',
                    style: context.text.bodySmall?.copyWith(fontSize: 11),
                  ),
                  const Spacer(),
                  Text(
                    Money.format(booking.total, display: displayCurrency),
                    style: context.text.titleSmall?.copyWith(
                      color: context.colors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 5,
                runSpacing: 5,
                children: [
                  StatusChip(
                    status: booking.bookingStatus,
                    compact: true,
                    kind: 'booking',
                  ),
                  StatusChip(
                    status: booking.paymentStatus,
                    compact: true,
                    kind: 'payment',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StaffBookingTile extends StatelessWidget {
  const StaffBookingTile({
    super.key,
    required this.booking,
    required this.displayCurrency,
    required this.onTap,
  });

  final StaffBookingRow booking;
  final String displayCurrency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.colors.outline),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      booking.guestName,
                      style: context.text.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    Money.format(booking.total, display: displayCurrency),
                    style: context.text.titleSmall?.copyWith(
                      color: context.colors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${booking.bookingReference} · Room ${booking.roomNumbers.join(', ')}',
                      style: context.text.bodySmall?.copyWith(fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${Dates.short(booking.checkIn)} → ${Dates.short(booking.checkOut)}',
                    style: context.text.bodySmall?.copyWith(fontSize: 11),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  StatusChip(
                    status: booking.bookingStatus,
                    compact: true,
                    kind: 'booking',
                  ),
                  const SizedBox(width: 5),
                  StatusChip(
                    status: booking.paymentStatus,
                    compact: true,
                    kind: 'payment',
                  ),
                  const Spacer(),
                  Text(
                    '${booking.nights}n · ${booking.adults}A'
                    '${booking.children > 0 ? ' ${booking.children}C' : ''}',
                    style: context.text.bodySmall?.copyWith(fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RoomStatusDot extends StatelessWidget {
  const RoomStatusDot({super.key, required this.status});

  final String status;

  Color _color(BuildContext context) {
    switch (status) {
      case 'AVAILABLE':
        return AppColors.success;
      case 'OCCUPIED':
      case 'RESERVED':
        return AppColors.info;
      case 'CLEANING':
        return AppColors.warning;
      default:
        return context.colors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(color: _color(context), shape: BoxShape.circle),
    );
  }
}

class StaffListHeader extends StatelessWidget {
  const StaffListHeader({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 18, 0, 10),
      child: Row(
        children: [
          Text(title, style: context.text.titleMedium),
          const SizedBox(width: 8),
          if (subtitle != null)
            Expanded(child: Text(subtitle!, style: context.text.bodySmall)),
        ],
      ),
    );
  }
}
