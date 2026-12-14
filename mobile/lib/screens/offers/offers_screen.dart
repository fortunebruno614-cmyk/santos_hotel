import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/content.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/responsive.dart';
import '../../providers/app_providers.dart';

class _Offer {
  const _Offer({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.image,
    required this.inclusions,
    required this.eligibility,
  });

  final String eyebrow;
  final String title;
  final String description;
  final String image;
  final List<String> inclusions;
  final String eligibility;
}

const _offers = [
  _Offer(
    eyebrow: 'MAKE TIME FOR YOURSELF',
    title: 'The Slow Weekend',
    description: 'Two unhurried nights, breakfast at your pace and a late checkout. A gentle invitation to do a little less.',
    image: AppContent.poolImage,
    inclusions: [
      'Two nights in your chosen room',
      'Breakfast for two, served whenever you wake',
      'Late checkout, subject to availability',
      'A quiet poolside welcome',
    ],
    eligibility: 'Friday–Sunday stays, subject to availability.',
  ),
  _Offer(
    eyebrow: 'MORE TIME, MORE MEMORIES',
    title: 'Stay a Little Longer',
    description: 'Settle in, explore at your own pace, and make yourself at home. Three nights or more, thoughtfully paced.',
    image: AppContent.suiteImage,
    inclusions: [
      'Three nights or more in a suite or room',
      'A locally inspired welcome amenity',
      'Flexible daily housekeeping',
      'Personal recommendations from our team',
    ],
    eligibility: 'Minimum three-night stay. Subject to availability.',
  ),
  _Offer(
    eyebrow: 'MOMENTS WORTH SHARING',
    title: 'Together at Santo',
    description: 'A considered escape for the people you love most, with space to gather and room to breathe.',
    image: AppContent.roomImage,
    inclusions: [
      'Connecting or neighbouring rooms where available',
      'A family-style breakfast',
      'A welcome treat for younger guests',
      'Help planning a special occasion',
    ],
    eligibility:
        'Ideal for families and small groups. Subject to availability.',
  ),
];

class OffersScreen extends ConsumerWidget {
  const OffersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider).value;
    return Scaffold(
      body: PageBody(
        child: RefreshIndicator(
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
                    icon: auth == null
                        ? const Icon(Icons.person_outline_rounded)
                        : CircleAvatar(
                            radius: 15,
                            backgroundColor: context.colors.primary,
                            child: Text(
                              auth.initials,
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
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: SizedBox(
                      height: 330,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          const AppImage(path: AppContent.poolImage),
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
                            left: 22,
                            right: 22,
                            bottom: 22,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'A LITTLE SOMETHING MORE',
                                  style: context.text.labelSmall?.copyWith(
                                    color: AppColors.goldSoft,
                                    letterSpacing: 1.8,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'More reasons\nto make it Santo.',
                                  style: context.text.displaySmall?.copyWith(
                                    color: Colors.white,
                                    fontSize: 34,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Thoughtful ideas for a stay that feels like you.',
                                  style: context.text.bodySmall?.copyWith(
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CURATED STAYS',
                        style: context.text.labelSmall?.copyWith(
                          color: AppColors.gold,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Your time. Beautifully spent.',
                        style: context.text.headlineMedium,
                      ),
                      const SizedBox(height: 18),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final wide =
                        constraints.crossAxisExtent >= AppBreakpoints.medium;
                    if (!wide) {
                      return SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _OfferCard(
                              offer: _offers[index],
                              onTap: () => _showOffer(context, _offers[index]),
                            ),
                          ),
                          childCount: _offers.length,
                        ),
                      );
                    }
                    return SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 480,
                            mainAxisExtent: 470,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                          ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => _OfferCard(
                          offer: _offers[index],
                          onTap: () => _showOffer(context, _offers[index]),
                        ),
                        childCount: _offers.length,
                      ),
                    );
                  },
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.colors.surfaceContainerHighest.withValues(
                        alpha: 0.5,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 19,
                          color: AppColors.gold,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Ask our reservations team about dates, eligibility and inclusions. Offers are confirmed at booking.',
                            style: context.text.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => context.push('/contact'),
                          child: const Text('Contact hotel'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => context.go('/rooms'),
                          child: const Text('Explore rooms'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 34)),
            ],
          ),
        ),
      ),
    );
  }

  void _showOffer(BuildContext context, _Offer offer) {
    final outerContext = context;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 170,
                  width: double.infinity,
                  child: AppImage(path: offer.image),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                offer.eyebrow,
                style: context.text.labelSmall?.copyWith(
                  color: AppColors.gold,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(height: 6),
              Text(offer.title, style: context.text.headlineMedium),
              const SizedBox(height: 8),
              Text(
                offer.description,
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              Text('Included', style: context.text.titleMedium),
              const SizedBox(height: 8),
              ...offer.inclusions.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(item, style: context.text.bodyMedium),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text('Eligibility', style: context.text.titleMedium),
              const SizedBox(height: 5),
              Text(offer.eligibility, style: context.text.bodySmall),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        outerContext.push('/contact');
                      },
                      child: const Text('Ask about this offer'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        Navigator.pop(context);
                        outerContext.go('/rooms');
                      },
                      child: const Text('Explore rooms'),
                    ),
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

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer, required this.onTap});

  final _Offer offer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.colors.outline),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: AppImage(path: offer.image, width: double.infinity),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      offer.eyebrow,
                      style: context.text.labelSmall?.copyWith(
                        color: AppColors.gold,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(offer.title, style: context.text.titleLarge),
                    const SizedBox(height: 5),
                    Text(
                      offer.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          'Explore offer',
                          style: context.text.labelMedium?.copyWith(
                            color: context.colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 16,
                          color: context.colors.primary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
