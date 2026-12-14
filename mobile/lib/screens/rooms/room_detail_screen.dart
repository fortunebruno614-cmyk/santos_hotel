import '../../core/widgets/responsive.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/content.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/loading_button.dart';
import '../../core/widgets/search_sheet.dart';
import '../../models/booking.dart';
import '../../models/catalog.dart';
import '../../providers/app_providers.dart';

class RoomDetailScreen extends ConsumerStatefulWidget {
  const RoomDetailScreen({
    super.key,
    required this.slug,
    this.checkIn,
    this.checkOut,
    this.adults = 2,
    this.children = 0,
    this.rooms = 1,
  });

  final String slug;
  final String? checkIn;
  final String? checkOut;
  final int adults;
  final int children;
  final int rooms;

  @override
  ConsumerState<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends ConsumerState<RoomDetailScreen> {
  late StayQuery? _stay;
  final PageController _galleryController = PageController();
  int _galleryIndex = 0;

  @override
  void initState() {
    super.initState();
    _stay = widget.checkIn != null && widget.checkOut != null
        ? StayQuery(
            checkIn: widget.checkIn!,
            checkOut: widget.checkOut!,
            adults: widget.adults,
            children: widget.children,
            rooms: widget.rooms,
          )
        : null;
  }

  @override
  void dispose() {
    _galleryController.dispose();
    super.dispose();
  }

  Future<void> _chooseDates() async {
    final detail = ref.read(roomDetailProvider(widget.slug)).value;
    final result = await showStaySearchSheet(
      context,
      initial:
          _stay ??
          StayQuery(
            checkIn: Dates.defaultCheckIn(),
            checkOut: Dates.defaultCheckOut(),
            adults: 2,
          ),
      hotel: detail?.hotel,
    );
    if (result == null || !mounted) return;
    setState(() => _stay = result);
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(roomDetailProvider(widget.slug));
    return detail.when(
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          message: error.toString(),
          onRetry: () => ref.invalidate(roomDetailProvider(widget.slug)),
        ),
      ),
      data: (data) {
        final room = data.room;
        final images = <String>{
          ...room.images,
          AppContent.poolImage,
          AppContent.lobbyImage,
        }.toList();
        final listing = _stay == null
            ? null
            : ref.watch(availabilityListingProvider(_stay!));
        RoomType? availableRoom;
        for (final candidate in listing?.value?.rooms ?? const <RoomType>[]) {
          if (candidate.slug == room.slug) {
            availableRoom = candidate;
            break;
          }
        }
        final availableCount = availableRoom?.availableCount ?? 0;
        final canBook = _stay != null && availableCount >= (_stay?.rooms ?? 1);
        final price = availableRoom?.price?.nightlyRate ?? room.basePrice;

        return Scaffold(
          body: PageBody(
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  expandedHeight: 340,
                  pinned: true,
                  stretch: true,
                  leading: _CircleButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () =>
                        context.canPop() ? context.pop() : context.go('/rooms'),
                  ),
                  actions: [
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: _CircleButton(
                        icon: Icons.open_in_full_rounded,
                        onTap: () => _openGallery(images, _galleryIndex),
                      ),
                    ),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        PageView.builder(
                          controller: _galleryController,
                          itemCount: images.length,
                          onPageChanged: (index) =>
                              setState(() => _galleryIndex = index),
                          itemBuilder: (context, index) => GestureDetector(
                            onTap: () => _openGallery(images, index),
                            child: AppImage(path: images[index]),
                          ),
                        ),
                        const Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 120,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Color(0xAA000000)],
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 18,
                          left: 0,
                          right: 0,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              images.length,
                              (index) => AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                width: _galleryIndex == index ? 18 : 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: _galleryIndex == index
                                      ? Colors.white
                                      : Colors.white54,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 110),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              room.isSuite
                                  ? 'THE SUITE COLLECTION'
                                  : 'YOUR PERSONAL RETREAT',
                              style: context.text.labelSmall?.copyWith(
                                color: AppColors.gold,
                                letterSpacing: 1.8,
                              ),
                            ),
                            const Spacer(),
                            AppPill(
                              label: '${room.totalRooms} rooms',
                              icon: Icons.meeting_room_outlined,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(room.name, style: context.text.displaySmall),
                        const SizedBox(height: 10),
                        Text(
                          room.description.isEmpty
                              ? 'A thoughtfully considered space to unwind and feel at home.'
                              : room.description,
                          style: context.text.bodyMedium?.copyWith(
                            color: context.colors.onSurfaceVariant,
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            _Spec(
                              icon: Icons.people_outline_rounded,
                              label: '${room.maxAdults} guests',
                            ),
                            _Spec(icon: Icons.bed_outlined, label: room.bed),
                            const _Spec(
                              icon: Icons.bathtub_outlined,
                              label: 'En-suite',
                            ),
                            _Spec(
                              icon: Icons.child_care_outlined,
                              label:
                                  '${room.maxChildren} ${room.maxChildren == 1 ? 'child' : 'children'}',
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        _AvailabilityCard(
                          stay: _stay,
                          loading: listing?.isLoading ?? false,
                          availableCount: availableCount,
                          requested: _stay?.rooms ?? 0,
                          nightlyPrice: price,
                          currency: data.hotel.currency,
                          displayCurrency: ref.watch(displayCurrencyProvider),
                          nights: _stay == null
                              ? 0
                              : Dates.nights(_stay!.checkIn, _stay!.checkOut),
                          stayTotal: availableRoom?.price?.stayTotal,
                          onChangeDates: _chooseDates,
                        ),
                        const SizedBox(height: 28),
                        Text('The space', style: context.text.headlineSmall),
                        const SizedBox(height: 10),
                        Text(
                          'Settle into ${room.name}, where natural materials, soft light and thoughtful details create an easy sense of calm. '
                          'Every room is designed for the way you want to stay — whether that is a quiet morning, a long bath, or a slow evening in.',
                          style: context.text.bodyMedium?.copyWith(
                            color: context.colors.onSurfaceVariant,
                            height: 1.65,
                          ),
                        ),
                        if (room.amenities.isNotEmpty) ...[
                          const SizedBox(height: 28),
                          Text('Comforts', style: context.text.headlineSmall),
                          const SizedBox(height: 12),
                          ...room.amenities.map(
                            (amenity) => Padding(
                              padding: const EdgeInsets.only(bottom: 11),
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: context.colors.primary.withValues(
                                        alpha: 0.08,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      _amenityIcon(amenity),
                                      size: 18,
                                      color: context.colors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(amenity, style: context.text.bodyMedium),
                                ],
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 22),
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
                              Row(
                                children: [
                                  Icon(
                                    Icons.location_on_outlined,
                                    color: context.colors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'The hotel',
                                    style: context.text.titleMedium,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                data.hotel.address,
                                style: context.text.bodySmall,
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: InfoRow(
                                      label: 'Check-in',
                                      value: 'From ${data.hotel.checkInTime}',
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: InfoRow(
                                      label: 'Check-out',
                                      value: 'By ${data.hotel.checkOutTime}',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: () => _openDirections(data.hotel),
                                icon: const Icon(Icons.map_outlined, size: 18),
                                label: const Text('Open directions'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: context.colors.surface,
              border: Border(top: BorderSide(color: context.colors.outline)),
            ),
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            Money.format(
                              price,
                              currency: data.hotel.currency,
                              display: ref.watch(displayCurrencyProvider),
                            ),
                            style: context.text.titleLarge?.copyWith(
                              color: context.colors.primary,
                            ),
                          ),
                        ),
                        Text('per night', style: context.text.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    flex: 5,
                    child: LoadingButton(
                      label: canBook ? 'Book this room' : 'Check dates',
                      icon: canBook
                          ? Icons.arrow_forward_rounded
                          : Icons.calendar_month_outlined,
                      onPressed: canBook
                          ? () {
                              final ids = availableRoom!.availableRoomIds
                                  .take(_stay!.rooms)
                                  .toList();
                              context.push(
                                '/checkout?checkIn=${_stay!.checkIn}'
                                '&checkOut=${_stay!.checkOut}&adults=${_stay!.adults}'
                                '&children=${_stay!.children}&roomIds=${ids.join(',')}',
                              );
                            }
                          : _chooseDates,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  IconData _amenityIcon(String amenity) {
    final text = amenity.toLowerCase();
    if (text.contains('wi-fi') || text.contains('wifi')) {
      return Icons.wifi_rounded;
    }
    if (text.contains('air')) return Icons.ac_unit_rounded;
    if (text.contains('tv')) return Icons.tv_rounded;
    if (text.contains('fridge')) return Icons.kitchen_outlined;
    if (text.contains('bath')) return Icons.bathtub_outlined;
    if (text.contains('coffee')) return Icons.coffee_outlined;
    if (text.contains('bed')) return Icons.bed_outlined;
    return Icons.check_circle_outline_rounded;
  }

  Future<void> _openDirections(Hotel hotel) async {
    final uri = hotel.hasCoordinates
        ? Uri.parse(
            'https://www.google.com/maps/search/?api=1&query=${hotel.latitude},${hotel.longitude}',
          )
        : Uri.parse(
            'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(hotel.address)}',
          );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _openGallery(List<String> images, int initial) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black,
      builder: (context) => _GalleryDialog(images: images, initial: initial),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Material(
        color: Colors.black.withValues(alpha: 0.35),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }
}

class _Spec extends StatelessWidget {
  const _Spec({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return AppPill(label: label, icon: icon);
  }
}

class _AvailabilityCard extends StatelessWidget {
  const _AvailabilityCard({
    required this.stay,
    required this.loading,
    required this.availableCount,
    required this.requested,
    required this.nightlyPrice,
    required this.currency,
    required this.displayCurrency,
    required this.nights,
    required this.onChangeDates,
    this.stayTotal,
  });

  final StayQuery? stay;
  final bool loading;
  final int availableCount;
  final int requested;
  final String nightlyPrice;
  final String currency;
  final String displayCurrency;
  final int nights;
  final String? stayTotal;
  final VoidCallback onChangeDates;

  @override
  Widget build(BuildContext context) {
    final enough = availableCount >= requested && requested > 0;
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: enough
            ? AppColors.forest
            : context.colors.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                enough
                    ? Icons.check_circle_outline_rounded
                    : Icons.calendar_month_outlined,
                color: enough ? AppColors.goldSoft : context.colors.primary,
                size: 21,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  stay == null
                      ? 'Choose your dates'
                      : loading
                      ? 'Checking availability…'
                      : enough
                      ? '$availableCount rooms available'
                      : availableCount == 0
                      ? 'No rooms for these dates'
                      : 'Only $availableCount room${availableCount == 1 ? '' : 's'} left',
                  style: context.text.titleSmall?.copyWith(
                    color: enough ? Colors.white : context.colors.onSurface,
                  ),
                ),
              ),
              if (loading)
                const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                TextButton(
                  onPressed: onChangeDates,
                  style: TextButton.styleFrom(
                    foregroundColor: enough
                        ? AppColors.goldSoft
                        : context.colors.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                  child: Text(stay == null ? 'Select dates' : 'Change'),
                ),
            ],
          ),
          if (stay != null && enough && nights > 0) ...[
            const SizedBox(height: 10),
            Text(
              '${Dates.display(stay!.checkIn)} → ${Dates.display(stay!.checkOut)}',
              style: context.text.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.75),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  Money.format(
                    nightlyPrice,
                    currency: currency,
                    display: displayCurrency,
                  ),
                  style: context.text.titleLarge?.copyWith(color: Colors.white),
                ),
                Text(
                  ' / night',
                  style: context.text.bodySmall?.copyWith(
                    color: Colors.white70,
                  ),
                ),
                const Spacer(),
                if (stayTotal != null)
                  Text(
                    '${Money.format(stayTotal, currency: currency, display: displayCurrency)} total',
                    style: context.text.titleSmall?.copyWith(
                      color: AppColors.goldSoft,
                    ),
                  ),
              ],
            ),
          ] else if (stay == null) ...[
            const SizedBox(height: 8),
            Text(
              'Live availability and the exact stay total appear here.',
              style: context.text.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _GalleryDialog extends StatefulWidget {
  const _GalleryDialog({required this.images, required this.initial});

  final List<String> images;
  final int initial;

  @override
  State<_GalleryDialog> createState() => _GalleryDialogState();
}

class _GalleryDialogState extends State<_GalleryDialog> {
  late final PageController _controller = PageController(
    initialPage: widget.initial,
  );
  late int _index = widget.initial;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text('${_index + 1} / ${widget.images.length}'),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.images.length,
        onPageChanged: (index) => setState(() => _index = index),
        itemBuilder: (context, index) => InteractiveViewer(
          minScale: 1,
          maxScale: 4,
          child: Center(
            child: AppImage(path: widget.images[index], fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}
