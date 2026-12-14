import 'package:material_ui/material_ui.dart';

import '../../models/catalog.dart';
import 'responsive.dart';
import 'room_card.dart';

/// A sliver list of room cards that becomes a responsive grid on wide screens.
///
/// Phones keep the familiar full-width cards; desktop/laptop windows get two or
/// three columns without duplicating the card layout.
class SliverRoomCards extends StatelessWidget {
  const SliverRoomCards({
    super.key,
    required this.rooms,
    required this.currency,
    required this.displayCurrency,
    required this.onTap,
    this.onBook,
    this.availableFor,
    this.nights,
    this.padding = const EdgeInsets.fromLTRB(20, 10, 20, 30),
  });

  final List<RoomType> rooms;
  final String currency;
  final String displayCurrency;
  final ValueChanged<RoomType> onTap;
  final ValueChanged<RoomType>? onBook;
  final int? Function(RoomType room)? availableFor;
  final int? nights;
  final EdgeInsets padding;

  Widget _card(BuildContext context, RoomType room) {
    return RoomCard(
      room: room,
      currency: currency,
      displayCurrency: displayCurrency,
      available: availableFor?.call(room),
      stayNights: nights,
      onTap: () => onTap(room),
      onBook: onBook == null ? null : () => onBook!(room),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.crossAxisExtent;
        if (width < AppBreakpoints.medium) {
          return SliverPadding(
            padding: padding,
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _card(context, rooms[index]),
                ),
                childCount: rooms.length,
              ),
            ),
          );
        }

        return SliverPadding(
          padding: padding,
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 440,
              mainAxisExtent: 500,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) => _card(context, rooms[index]),
              childCount: rooms.length,
            ),
          ),
        );
      },
    );
  }
}
