import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/content.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/responsive_rooms.dart';
import '../../core/widgets/search_sheet.dart';
import '../../models/booking.dart';
import '../../models/catalog.dart';
import '../../providers/app_providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  StayQuery _stay = StayQuery(
    checkIn: Dates.defaultCheckIn(),
    checkOut: Dates.defaultCheckOut(),
    adults: 2,
  );
  bool _overHero = true;

  bool _onScroll(ScrollNotification notification) {
    final over = notification.metrics.pixels < 280;
    if (over != _overHero) setState(() => _overHero = over);
    return false;
  }

  Future<void> _openSearch([StayQuery? initial]) async {
    final catalog = ref.read(catalogProvider).value;
    final result = await showStaySearchSheet(
      context,
      initial: initial ?? _stay,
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
    final hotel = catalog.value?.hotel;
    final hero = catalog.value?.contentFor('home.hero');

    final lightIcons = _overHero || context.isDark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightIcons
          ? SystemUiOverlayStyle.light.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarIconBrightness: Brightness.light,
            )
          : SystemUiOverlayStyle.dark.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarIconBrightness: Brightness.dark,
            ),
      child: Scaffold(
        body: PageBody(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(catalogProvider);
              await ref.read(catalogProvider.future);
            },
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: _Hero(
                      hotelName: hotel?.name ?? AppContent.brandName,
                      eyebrow: AppContent.heroEyebrow,
                      title: hero?.title.isNotEmpty == true
                          ? hero!.title
                          : AppContent.heroTitleFallback,
                      body: hero?.body.isNotEmpty == true
                          ? hero!.body
                          : AppContent.heroBodyFallback,
                      userInitials: auth.value?.initials,
                      onAccount: () => context.go('/account'),
                      onExplore: () => context.go('/rooms'),
                      onBook: _openSearch,
                      onConcierge: () => context.push('/contact'),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _SearchCard(stay: _stay, onTap: _openSearch),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 34, 20, 0),
                      child: SectionHeader(
                        eyebrow: 'Rooms & suites',
                        title: 'A space to call your own.',
                        subtitle: 'Unwind in thoughtfully designed spaces, where every detail feels just right.',
                        actionLabel: 'Explore all',
                        onAction: () => context.go('/rooms'),
                      ),
                    ),
                  ),
                  catalog.when(
                    loading: () =>
                        const SliverToBoxAdapter(child: _CatalogLoading()),
                    error: (error, _) => SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                        child: ErrorView(
                          message: error.toString(),
                          onRetry: () => ref.invalidate(catalogProvider),
                          secondaryLabel: 'Server settings',
                          onSecondary: () => context.push('/connection'),
                        ),
                      ),
                    ),
                    data: (data) => SliverRoomCards(
                      rooms: data.rooms.take(3).toList(),
                      currency: data.hotel.currency,
                      displayCurrency: ref.watch(displayCurrencyProvider),
                      onTap: (room) => context.push('/room/${room.slug}'),
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                    ),
                  ),
                  SliverToBoxAdapter(child: _PromiseStrip()),
                  const SliverToBoxAdapter(child: _FeaturedRooms()),
                  SliverToBoxAdapter(
                    child: catalog.maybeWhen(
                      data: (data) => _Gallery(
                        images: data.gallery.isEmpty
                            ? AppContent.galleryImages
                            : data.gallery,
                      ),
                      orElse: () => const SizedBox.shrink(),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 38, 20, 0),
                      child: SectionHeader(
                        eyebrow: 'A little something more',
                        title: 'Make the most of your stay.',
                        actionLabel: 'View offers',
                        onAction: () => context.go('/offers'),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 218,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        children: const [
                          _OfferCard(
                            image: AppContent.poolImage,
                            eyebrow: 'MAKE TIME FOR YOURSELF',
                            title: 'The Slow Weekend',
                            body: 'Two unhurried nights, breakfast at your pace and a late checkout.',
                          ),
                          SizedBox(width: 14),
                          _OfferCard(
                            image: AppContent.suiteImage,
                            eyebrow: 'MORE TIME, MORE MEMORIES',
                            title: 'Stay a Little Longer',
                            body: 'Settle in, explore at your own pace, and make yourself at home.',
                          ),
                          SizedBox(width: 14),
                          _OfferCard(
                            image: AppContent.roomImage,
                            eyebrow: 'MOMENTS WORTH SHARING',
                            title: 'Together at Santo',
                            body: 'A considered escape for the people you love most.',
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(child: _ReviewSection()),
                  SliverToBoxAdapter(
                    child: _LocationSection(
                      hotel: hotel,
                      onContact: () => context.push('/contact'),
                      onDirections: () => _openDirections(hotel),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _Footer(
                      onHotel: () => context.push('/hotel'),
                      onOffers: () => context.go('/offers'),
                      onStaff: () => context.push('/staff'),
                      onBookings: () => context.go('/account'),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 34)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openDirections(Hotel? hotel) async {
    if (hotel == null) return;
    final uri = hotel.hasCoordinates
        ? Uri.parse(
            'https://www.google.com/maps/search/?api=1&query=${hotel.latitude},${hotel.longitude}',
          )
        : Uri.parse(
            'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(hotel.address)}',
          );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.hotelName,
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.onAccount,
    required this.onExplore,
    required this.onBook,
    required this.onConcierge,
    this.userInitials,
  });

  final String hotelName;
  final String eyebrow;
  final String title;
  final String body;
  final String? userInitials;
  final VoidCallback onAccount;
  final VoidCallback onExplore;
  final VoidCallback onBook;
  final VoidCallback onConcierge;

  @override
  Widget build(BuildContext context) {
    final height = (MediaQuery.sizeOf(context).height * 0.68).clamp(
      520.0,
      680.0,
    );
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const AppImage(path: AppContent.lobbyImage),
          const DecoratedBox(
            decoration: BoxDecoration(gradient: AppGradients.hero),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const BrandMark(light: true, compact: true),
                      Row(
                        children: [
                          _HeroIcon(
                            icon: Icons.chat_bubble_outline_rounded,
                            onTap: onConcierge,
                            tooltip: 'Talk to us',
                          ),
                          const SizedBox(width: 10),
                          _HeroIcon(
                            label: userInitials,
                            icon: Icons.person_outline_rounded,
                            onTap: onAccount,
                            tooltip: 'My Santo',
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Container(width: 26, height: 1, color: AppColors.gold),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          eyebrow,
                          style: context.text.labelSmall?.copyWith(
                            color: AppColors.goldSoft,
                            letterSpacing: 1.7,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.displayMedium?.copyWith(
                      color: Colors.white,
                      fontSize: 40,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    body,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.88),
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: onBook,
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.forest,
                          ),
                          child: const Text('Book your stay'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: onExplore,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.55),
                            ),
                          ),
                          child: const Text('Explore rooms'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'A considered stay. A genuine welcome.',
                          style: context.text.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                      Text(
                        hotelName.toUpperCase(),
                        style: context.text.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.65),
                          letterSpacing: 1.4,
                        ),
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

class _HeroIcon extends StatelessWidget {
  const _HeroIcon({
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.label,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onTap,
        radius: 26,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.13),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
          ),
          alignment: Alignment.center,
          child: label == null
              ? Icon(icon, color: Colors.white, size: 20)
              : Text(
                  label!,
                  style: context.text.labelLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    );
  }
}

class _SearchCard extends StatelessWidget {
  const _SearchCard({required this.stay, required this.onTap});

  final StayQuery stay;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Material(
        color: context.colors.surface,
        elevation: 8,
        shadowColor: Colors.black.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _SearchCell(
                        label: 'CHECK-IN',
                        value: Dates.display(stay.checkIn),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 38,
                      color: context.colors.outline,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 14),
                        child: _SearchCell(
                          label: 'CHECK-OUT',
                          value: Dates.display(stay.checkOut),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Icon(
                      Icons.people_outline_rounded,
                      size: 18,
                      color: context.colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${stay.adults} adults · ${stay.children} children · ${stay.rooms} room${stay.rooms == 1 ? '' : 's'}',
                        style: context.text.bodySmall,
                      ),
                    ),
                    FilledButton(
                      onPressed: onTap,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 17),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.search_rounded, size: 18),
                          SizedBox(width: 6),
                          Text('Search'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchCell extends StatelessWidget {
  const _SearchCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.text.labelSmall?.copyWith(letterSpacing: 1.5),
        ),
        const SizedBox(height: 4),
        Text(value, style: context.text.titleSmall),
      ],
    );
  }
}

/// Rooms skeleton that escalates: if the catalog request is still pending
/// after 10 seconds, the guest gets an explanation and a way out instead of
/// an endless shimmer (unreachable server, wrong server address, no network).
class _CatalogLoading extends ConsumerStatefulWidget {
  const _CatalogLoading();

  @override
  ConsumerState<_CatalogLoading> createState() => _CatalogLoadingState();
}

class _CatalogLoadingState extends ConsumerState<_CatalogLoading> {
  Timer? _timer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 10), () {
      if (mounted) setState(() => _slow = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_slow) return const _RoomsSkeleton();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _RoomsSkeleton(),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.colors.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Still connecting…', style: context.text.titleSmall),
                const SizedBox(height: 4),
                Text(
                  'The hotel server is taking longer than usual. Check your '
                  'connection or the server address, then try again.',
                  style: context.text.bodySmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => ref.invalidate(catalogProvider),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Try again'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/connection'),
                      icon: const Icon(Icons.dns_rounded, size: 18),
                      label: const Text('Server settings'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RoomsSkeleton extends StatelessWidget {
  const _RoomsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        children: List.generate(
          2,
          (_) => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                SkeletonBox(height: 180, radius: 18),
                SizedBox(height: 12),
                SkeletonBox(width: 180, height: 18),
                SizedBox(height: 8),
                SkeletonBox(width: 240, height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PromiseStrip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.check_circle_outline_rounded, 'Your stay, your way'),
      (Icons.check_circle_outline_rounded, 'Clear prices, no surprises'),
      (Icons.check_circle_outline_rounded, 'A warm welcome awaits'),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 30, 20, 2),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: context.colors.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            for (final item in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Icon(item.$1, size: 17, color: AppColors.success),
                    const SizedBox(width: 9),
                    // Expanded so long promises wrap instead of pushing the
                    // row past the card on narrow phones.
                    Expanded(
                      child: Text(item.$2, style: context.text.bodySmall),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            Text(
              'Live room availability · Secure booking',
              style: context.text.labelSmall?.copyWith(
                color: context.colors.primary,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedRooms extends StatelessWidget {
  const _FeaturedRooms();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 36, 0, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            eyebrow: 'The Santo difference',
            title: "It's the little things\nthat make a stay.",
            subtitle: 'Considered spaces. Meaningful moments. Hospitality that feels personal.',
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 84,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _Promise(Icons.spa_outlined, 'Thoughtfully designed'),
                _Promise(Icons.waving_hand_outlined, 'A genuine welcome'),
                _Promise(Icons.coffee_outlined, 'Room to slow down'),
                _Promise(Icons.auto_awesome_outlined, 'Comfort, considered'),
                const SizedBox(width: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Promise extends StatelessWidget {
  const _Promise(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 126,
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border.all(color: context.colors.outline),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 21, color: AppColors.gold),
          const Spacer(),
          Text(label, style: context.text.bodySmall, maxLines: 2),
        ],
      ),
    );
  }
}

class _Gallery extends StatelessWidget {
  const _Gallery({required this.images});

  final List<String> images;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SectionHeader(
              eyebrow: 'A glimpse of Santo',
              title: 'Picture yourself here.',
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 250,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: images.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) => ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  width: 196,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AppImage(path: images[index]),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0x99000000)],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 14,
                        right: 14,
                        bottom: 14,
                        child: Text(
                          const [
                            'Welcoming spaces',
                            'Quiet moments',
                            'A peaceful room',
                            'Room to unwind',
                            'A considered stay',
                          ][index % 5],
                          style: context.text.titleSmall?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.image,
    required this.eyebrow,
    required this.title,
    required this.body,
  });

  final String image;
  final String eyebrow;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 286,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AppImage(path: image),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x22000000), Color(0xCC000000)],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    eyebrow,
                    style: context.text.labelSmall?.copyWith(
                      color: AppColors.goldSoft,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    title,
                    style: context.text.titleLarge?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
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

class _ReviewSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 42, 20, 0),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.forest,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'THE GUEST EXPERIENCE',
              style: context.text.labelSmall?.copyWith(
                color: AppColors.goldSoft,
                letterSpacing: 1.8,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              '“A beautiful space to slow down. Every detail felt thoughtful, and the whole stay was wonderfully effortless.”',
              style: context.text.headlineSmall?.copyWith(
                color: Colors.white,
                height: 1.4,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                ...List.generate(
                  5,
                  (_) => const Padding(
                    padding: EdgeInsets.only(right: 2),
                    child: Icon(
                      Icons.star_rounded,
                      color: AppColors.goldSoft,
                      size: 17,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Guest rating · Leisure stay',
                    style: context.text.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationSection extends StatelessWidget {
  const _LocationSection({
    required this.hotel,
    required this.onContact,
    required this.onDirections,
  });

  final Hotel? hotel;
  final VoidCallback onContact;
  final VoidCallback onDirections;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 42, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            eyebrow: 'Your next chapter starts here',
            title: 'A place to arrive.\nA reason to linger.',
            subtitle: hotel?.address,
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: context.colors.outline),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        hotel?.address ?? AppContent.address,
                        style: context.text.bodyMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _MiniInfo(
                        label: 'CHECK-IN',
                        value:
                            'From ${hotel?.checkInTime ?? AppContent.checkInTime}',
                      ),
                    ),
                    Expanded(
                      child: _MiniInfo(
                        label: 'CHECK-OUT',
                        value:
                            'By ${hotel?.checkOutTime ?? AppContent.checkOutTime}',
                      ),
                    ),
                    Expanded(
                      child: _MiniInfo(
                        label: 'FREE CANCEL',
                        value:
                            '${hotel?.cancellationWindowHours ?? AppContent.cancellationWindowHours}h before',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onDirections,
                        child: const Text('Directions'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: onContact,
                        child: const Text('Get in touch'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniInfo extends StatelessWidget {
  const _MiniInfo({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.text.labelSmall?.copyWith(letterSpacing: 1.1),
        ),
        const SizedBox(height: 3),
        Text(value, style: context.text.bodySmall),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.onHotel,
    required this.onOffers,
    required this.onStaff,
    required this.onBookings,
  });

  final VoidCallback onHotel;
  final VoidCallback onOffers;
  final VoidCallback onStaff;
  final VoidCallback onBookings;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 46),
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
      color: context.isDark ? AppColors.darkSurface : AppColors.sand,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BrandMark(),
          const SizedBox(height: 12),
          Text(AppContent.footerNote, style: context.text.bodySmall),
          const SizedBox(height: 20),
          Wrap(
            spacing: 18,
            runSpacing: 10,
            children: [
              _FooterLink(label: 'The hotel', onTap: onHotel),
              _FooterLink(label: 'Offers', onTap: onOffers),
              _FooterLink(label: 'My bookings', onTap: onBookings),
              _FooterLink(label: 'Staff portal', onTap: onStaff),
            ],
          ),
          const SizedBox(height: 22),
          Divider(color: context.colors.outline),
          const SizedBox(height: 14),
          Text(
            AppContent.copyrightNotice(),
            style: context.text.bodySmall?.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Text(
        label,
        style: context.text.bodySmall?.copyWith(
          fontWeight: FontWeight.w600,
          decoration: TextDecoration.underline,
          decorationColor: context.colors.outline,
        ),
      ),
    );
  }
}
