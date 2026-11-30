import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/room_card.dart';
import '../../core/widgets/search_sheet.dart';
import '../../models/booking.dart';
import '../../providers/app_providers.dart';

class RoomsScreen extends ConsumerStatefulWidget {
  const RoomsScreen({super.key, this.filter});

  final String? filter;

  @override
  ConsumerState<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends ConsumerState<RoomsScreen> {
  String _filter = 'all';
  StayQuery _stay = StayQuery(
    checkIn: Dates.defaultCheckIn(),
    checkOut: Dates.defaultCheckOut(),
    adults: 2,
  );

  @override
  void initState() {
    super.initState();
    if (widget.filter == 'suites') _filter = 'suites';
  }

  Future<void> _search() async {
    final catalog = ref.read(catalogProvider).value;
    final result = await showStaySearchSheet(
      context,
      initial: _stay,
      hotel: catalog?.hotel,
    );
    if (result == null || !mounted) return;
    setState(() => _stay = result);
    context.push(
      '/search?checkIn=${result.checkIn}&checkOut=${result.checkOut}'
      '&adults=${result.adults}&children=${result.children}&rooms=${result.rooms}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogProvider);
    final auth = ref.watch(authControllerProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(catalogProvider);
          await ref.read(catalogProvider.future);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              pinned: true,
              floating: true,
              title: const BrandMark(compact: true, showHotel: false),
              actions: [
                IconButton(
                  tooltip: 'My Santo',
                  onPressed: () => context.go('/account'),
                  icon: auth.value == null
                      ? const Icon(Icons.person_outline_rounded)
                      : CircleAvatar(
                          radius: 15,
                          backgroundColor: context.colors.primary,
                          child: Text(
                            auth.value!.initials,
                            style: context.text.labelSmall?.copyWith(
                              color: context.colors.onPrimary,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: 8),
              ],
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ROOMS & SUITES',
                      style: context.text.labelSmall?.copyWith(
                        color: AppColors.gold,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'A space to call your own.',
                      style: context.text.displaySmall,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Unwind in thoughtfully designed spaces, where every detail feels just right.',
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.forest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_month_outlined,
                            color: Colors.white,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${Dates.display(_stay.checkIn)} → ${Dates.display(_stay.checkOut)}',
                                  style: context.text.titleSmall?.copyWith(
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  '${_stay.adults} adults · ${_stay.children} children · ${_stay.rooms} room${_stay.rooms == 1 ? '' : 's'}',
                                  style: context.text.bodySmall?.copyWith(
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton(
                            onPressed: _search,
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.forest,
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                            ),
                            child: const Text('Dates'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterChip(
                            label: 'All rooms',
                            selected: _filter == 'all',
                            onTap: () => setState(() => _filter = 'all'),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Suites',
                            selected: _filter == 'suites',
                            onTap: () => setState(() => _filter = 'suites'),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Classic rooms',
                            selected: _filter == 'classic',
                            onTap: () => setState(() => _filter = 'classic'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
            catalog.when(
              loading: () => SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => const Padding(
                    padding: EdgeInsets.fromLTRB(20, 14, 20, 0),
                    child: SkeletonBox(height: 260, radius: 18),
                  ),
                  childCount: 3,
                ),
              ),
              error: (error, _) => SliverFillRemaining(
                hasScrollBody: false,
                child: ErrorView(
                  message: error.toString(),
                  onRetry: () => ref.invalidate(catalogProvider),
                ),
              ),
              data: (data) {
                var rooms = data.rooms;
                if (_filter == 'suites') {
                  rooms = rooms.where((room) => room.isSuite).toList();
                } else if (_filter == 'classic') {
                  rooms = rooms.where((room) => !room.isSuite).toList();
                }
                if (rooms.isEmpty) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: Icons.bed_outlined,
                      title: 'No rooms in this collection yet',
                      message: 'Try all rooms, or contact our reservations team for help.',
                      actionLabel: 'Show all rooms',
                      onAction: () => setState(() => _filter = 'all'),
                    ),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: RoomCard(
                          room: rooms[index],
                          currency: data.hotel.currency,
                          displayCurrency: ref.watch(displayCurrencyProvider),
                          onTap: () =>
                              context.push('/room/${rooms[index].slug}'),
                          onBook: () => _search(),
                        ),
                      ),
                      childCount: rooms.length,
                    ),
                  ),
                );
              },
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 34),
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/hotel'),
                  icon: const Icon(Icons.info_outline_rounded),
                  label: const Text('About the hotel'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      labelStyle: context.text.labelMedium?.copyWith(
        color: selected ? context.colors.onPrimary : context.colors.onSurface,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      selectedColor: context.colors.primary,
      backgroundColor: context.colors.surface,
      side: BorderSide(color: context.colors.outline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
    );
  }
}
