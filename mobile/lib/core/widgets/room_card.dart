import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../models/catalog.dart';

class RoomCard extends StatelessWidget {
  const RoomCard({
    super.key,
    required this.room,
    required this.currency,
    required this.displayCurrency,
    required this.onTap,
    this.onBook,
    this.available,
    this.stayNights,
    this.horizontal = false,
  });

  final RoomType room;
  final String currency;
  final String displayCurrency;
  final VoidCallback onTap;
  final VoidCallback? onBook;
  final int? available;
  final int? stayNights;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final priceSource = room.price?.nightlyRate ?? room.basePrice;
    final shown = Money.format(
      room.price?.nightlyRate ?? room.basePrice,
      currency: currency,
      display: displayCurrency,
    );
    final total = room.price?.stayTotal;
    final badge = available != null
        ? (available == 0 ? 'Fully booked' : '$available available')
        : (room.totalRooms > 0 ? '${room.totalRooms} rooms' : null);

    return Material(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.colors.outline),
          ),
          child: horizontal
              ? _horizontal(context, badge, shown, total, priceSource)
              : _vertical(context, badge, shown, total, priceSource),
        ),
      ),
    );
  }

  Widget _vertical(
    BuildContext context,
    String? badge,
    String shown,
    String? total,
    String priceSource,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            AspectRatio(
              aspectRatio: 16 / 10,
              child: AppImage(path: room.heroImage, width: double.infinity),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.52),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  room.isSuite ? 'SUITE COLLECTION' : 'GUEST FAVOURITE',
                  style: context.text.labelSmall?.copyWith(
                    color: Colors.white,
                    fontSize: 9,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
            if (available != null)
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: available == 0
                        ? AppColors.danger
                        : AppColors.success.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    '$available left',
                    style: context.text.labelSmall?.copyWith(
                      color: Colors.white,
                      fontSize: 9,
                    ),
                  ),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(room.name, style: context.text.titleLarge),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        shown,
                        style: context.text.titleMedium?.copyWith(
                          color: context.colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text('per night', style: context.text.bodySmall),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Icon(
                    Icons.bed_outlined,
                    size: 15,
                    color: context.colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      room.bed,
                      style: context.text.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    Icons.people_outline,
                    size: 15,
                    color: context.colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${room.maxAdults} guests',
                    style: context.text.bodySmall,
                  ),
                ],
              ),
              if (total != null && stayNights != null) ...[
                const SizedBox(height: 9),
                Text(
                  '${Money.format(total, currency: currency, display: displayCurrency)} '
                  'for ${stayNights == 1 ? '1 night' : '$stayNights nights'}',
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (onBook != null) ...[
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: available == 0 ? null : onBook,
                    child: Text(
                      available == 0 ? 'No rooms left' : 'Book this room',
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _horizontal(
    BuildContext context,
    String? badge,
    String shown,
    String? total,
    String priceSource,
  ) {
    return SizedBox(
      height: 132,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 124,
            child: AppImage(path: room.heroImage, height: double.infinity),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${room.bed} · ${room.maxAdults} guests',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall,
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          shown,
                          style: context.text.titleMedium?.copyWith(
                            color: context.colors.primary,
                          ),
                        ),
                      ),
                      if (available != null)
                        StatusChip(
                          status: available == 0 ? 'CANCELLED' : 'AVAILABLE',
                          compact: true,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
