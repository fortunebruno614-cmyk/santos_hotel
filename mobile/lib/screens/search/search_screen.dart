import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/search_sheet.dart';
import '../../models/booking.dart';
import '../../models/catalog.dart';
import '../../providers/app_providers.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({
    super.key,
    required this.checkIn,
    required this.checkOut,
    required this.adults,
    required this.children,
    required this.rooms,
  });

  final String? checkIn;
  final String? checkOut;
  final int adults;
  final int children;
  final int rooms;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late StayQuery _stay;
  String _sort = 'recommended';

  @override
  void initState() {
    super.initState();
    _stay = StayQuery(
      checkIn: widget.checkIn ?? Dates.defaultCheckIn(),
      checkOut: widget.checkOut ?? Dates.defaultCheckOut(),
      adults: widget.adults,
      children: widget.children,
      rooms: widget.rooms,
    );
  }

  Future<void> _editStay() async {
    final catalog = ref.read(catalogProvider).value;
    final result = await showStaySearchSheet(
      context,
      initial: _stay,
      hotel: catalog?.hotel,
    );
    if (result == null || !mounted) return;
    setState(() => _stay = result);
  }

  @override
  Widget build(BuildContext context) {
    final listing = ref.watch(availabilityListingProvider(_stay));
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/rooms'),
        ),
        title: const Text('Available rooms'),
        actions: [
          IconButton(
            tooltip: 'Change dates',
            onPressed: _editStay,
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: PageBody(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(availabilityListingProvider(_stay));
            await ref.read(availabilityListingProvider(_stay).future);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: InkWell(
                    onTap: _editStay,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        border: Border.all(color: context.colors.outline),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_month_outlined,
                            size: 19,
                            color: context.colors.primary,
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${Dates.display(_stay.checkIn)} → ${Dates.display(_stay.checkOut)}',
                                  style: context.text.titleSmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${Dates.nightsLabel(Dates.nights(_stay.checkIn, _stay.checkOut))} · '
                                  '${_stay.adults} adults · ${_stay.children} children · '
                                  '${_stay.rooms} room${_stay.rooms == 1 ? '' : 's'}',
                                  style: context.text.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.edit_outlined, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              listing.when(
                loading: () => SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => const Padding(
                        padding: EdgeInsets.only(bottom: 14),
                        child: SkeletonBox(height: 132, radius: 16),
                      ),
                      childCount: 4,
                    ),
                  ),
                ),
                error: (error, _) => SliverFillRemaining(
                  hasScrollBody: false,
                  child: ErrorView(
                    message: error.toString(),
                    onRetry: () =>
                        ref.invalidate(availabilityListingProvider(_stay)),
                  ),
                ),
                data: (data) {
                  if (data.error != null && data.rooms.isEmpty) {
                    return SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState(
                        icon: Icons.event_busy_outlined,
                        title: 'Those dates need a second look',
                        message: data.error!,
                        actionLabel: 'Change dates',
                        onAction: _editStay,
                      ),
                    );
                  }
                  if (data.rooms.isEmpty) {
                    return SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState(
                        icon: Icons.bed_outlined,
                        title: 'No rooms left for these dates',
                        message: 'Try a different date range or a smaller party. Our team is happy to help by phone too.',
                        actionLabel: 'Change dates',
                        onAction: _editStay,
                      ),
                    );
                  }

                  final rooms = [...data.rooms];
                  if (_sort == 'price_low') {
                    rooms.sort(
                      (a, b) =>
                          (double.tryParse(
                                    a.price?.nightlyRate ?? a.basePrice,
                                  ) ??
                                  0)
                              .compareTo(
                                double.tryParse(
                                      b.price?.nightlyRate ?? b.basePrice,
                                    ) ??
                                    0,
                              ),
                    );
                  } else if (_sort == 'price_high') {
                    rooms.sort(
                      (a, b) =>
                          (double.tryParse(
                                    b.price?.nightlyRate ?? b.basePrice,
                                  ) ??
                                  0)
                              .compareTo(
                                double.tryParse(
                                      a.price?.nightlyRate ?? a.basePrice,
                                    ) ??
                                    0,
                              ),
                    );
                  } else if (_sort == 'name') {
                    rooms.sort((a, b) => a.name.compareTo(b.name));
                  }

                  final header = Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${rooms.length} room type${rooms.length == 1 ? '' : 's'} available',
                            style: context.text.titleSmall,
                          ),
                        ),
                        PopupMenuButton<String>(
                          initialValue: _sort,
                          onSelected: (value) => setState(() => _sort = value),
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'recommended',
                              child: Text('Recommended'),
                            ),
                            PopupMenuItem(
                              value: 'price_low',
                              child: Text('Price: low to high'),
                            ),
                            PopupMenuItem(
                              value: 'price_high',
                              child: Text('Price: high to low'),
                            ),
                            PopupMenuItem(
                              value: 'name',
                              child: Text('Room name'),
                            ),
                          ],
                          child: AppPill(
                            label: _sort == 'price_low'
                                ? 'Price ↑'
                                : _sort == 'price_high'
                                ? 'Price ↓'
                                : _sort == 'name'
                                ? 'Name'
                                : 'Recommended',
                            icon: Icons.swap_vert_rounded,
                          ),
                        ),
                      ],
                    ),
                  );
                  Widget card(RoomType room) => _ResultCard(
                    room: room,
                    currency: data.currency,
                    displayCurrency: ref.watch(displayCurrencyProvider),
                    nights: Dates.nights(_stay.checkIn, _stay.checkOut),
                    onDetails: () => context.push(
                      '/room/${room.slug}?checkIn=${_stay.checkIn}'
                      '&checkOut=${_stay.checkOut}&adults=${_stay.adults}'
                      '&children=${_stay.children}&rooms=${_stay.rooms}',
                    ),
                    onBook: () {
                      final needed = _stay.rooms;
                      final available = room.availableRoomIds;
                      if (available.length < needed) {
                        showAppSnack(
                          context,
                          'Only ${available.length} room(s) of this type are free. Choose fewer rooms or another type.',
                          error: true,
                        );
                        return;
                      }
                      final selected = available.take(needed).toList();
                      context.push(
                        '/checkout?checkIn=${_stay.checkIn}'
                        '&checkOut=${_stay.checkOut}&adults=${_stay.adults}'
                        '&children=${_stay.children}&roomIds=${selected.join(',')}',
                      );
                    },
                  );

                  return SliverMainAxisGroup(
                    slivers: [
                      SliverToBoxAdapter(child: header),
                      SliverLayoutBuilder(
                        builder: (context, constraints) {
                          if (constraints.crossAxisExtent <
                              AppBreakpoints.medium) {
                            return SliverPadding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 34),
                              sliver: SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) => Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: card(rooms[index]),
                                  ),
                                  childCount: rooms.length,
                                ),
                              ),
                            );
                          }
                          return SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 34),
                            sliver: SliverGrid(
                              gridDelegate:
                                  const SliverGridDelegateWithMaxCrossAxisExtent(
                                    maxCrossAxisExtent: 460,
                                    mainAxisExtent: 520,
                                    crossAxisSpacing: 16,
                                    mainAxisSpacing: 16,
                                  ),
                              delegate: SliverChildBuilderDelegate(
                                (context, index) => card(rooms[index]),
                                childCount: rooms.length,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.room,
    required this.currency,
    required this.displayCurrency,
    required this.nights,
    required this.onDetails,
    required this.onBook,
  });

  final RoomType room;
  final String currency;
  final String displayCurrency;
  final int nights;
  final VoidCallback onDetails;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final nightly = room.price?.nightlyRate ?? room.basePrice;
    final total = room.price?.stayTotal;
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.colors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onDetails,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 8.6,
                  child: AppImage(path: room.heroImage, width: double.infinity),
                ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: AppPill(
                    label: room.isSuite ? 'Suite' : 'Room',
                    background: Colors.black.withValues(alpha: 0.55),
                    color: Colors.white,
                  ),
                ),
                if (room.availableCount != null)
                  Positioned(
                    right: 12,
                    top: 12,
                    child: AppPill(
                      label: '${room.availableCount} left',
                      icon: Icons.check_circle_outline_rounded,
                      background: AppColors.success,
                      color: Colors.white,
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(room.name, style: context.text.titleLarge),
                            const SizedBox(height: 3),
                            Text(
                              '${room.bed} · Up to ${room.maxAdults} adults',
                              style: context.text.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            Money.format(
                              nightly,
                              currency: currency,
                              display: displayCurrency,
                            ),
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
                  if (total != null && nights > 0) ...[
                    const SizedBox(height: 8),
                    Text(
                      '${Money.format(total, currency: currency, display: displayCurrency)} '
                      'total for ${Dates.nightsLabel(nights)}',
                      style: context.text.bodySmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 13),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: onDetails,
                          child: const Text('View details'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: (room.availableCount ?? 0) > 0
                              ? onBook
                              : null,
                          child: Text(
                            (room.availableCount ?? 0) > 0
                                ? 'Book'
                                : 'Sold out',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
