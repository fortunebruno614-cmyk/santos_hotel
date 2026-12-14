import '../../core/widgets/responsive.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/content.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../providers/app_providers.dart';

class HotelScreen extends ConsumerWidget {
  const HotelScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider);
    final hotel = catalog.value?.hotel;
    final rawDescription = hotel?.description?.trim();
    final about =
        rawDescription == null ||
            rawDescription.isEmpty ||
            rawDescription.toLowerCase().contains('demo environment')
        ? AppContent.aboutBody
        : rawDescription;
    final gallery = catalog.value?.gallery ?? AppContent.galleryImages;

    return Scaffold(
      body: PageBody(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 300,
              pinned: true,
              leading: IconButton(
                onPressed: () =>
                    context.canPop() ? context.pop() : context.go('/'),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    const AppImage(path: AppContent.lobbyImage),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x11000000), Color(0xBB000000)],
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
                            'THE HOTEL',
                            style: context.text.labelSmall?.copyWith(
                              color: AppColors.goldSoft,
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            hotel?.name ?? AppContent.brandName,
                            style: context.text.displaySmall?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            hotel?.address ?? AppContent.addressShort,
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
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppContent.aboutHeadline,
                      style: context.text.headlineMedium,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      about,
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.onSurfaceVariant,
                        height: 1.65,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: _Stat(
                            value: '${catalog.value?.inventory.length ?? 12}',
                            label: 'rooms',
                          ),
                        ),
                        Expanded(
                          child: _Stat(
                            value: hotel?.checkInTime ?? AppContent.checkInTime,
                            label: 'check-in',
                          ),
                        ),
                        Expanded(
                          child: _Stat(
                            value:
                                hotel?.checkOutTime ?? AppContent.checkOutTime,
                            label: 'check-out',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    Text(
                      'The Santo difference',
                      style: context.text.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    const _FeatureRow(
                      icon: Icons.spa_outlined,
                      title: 'Thoughtfully designed',
                      body: 'Spaces that balance beautiful details with everyday comfort.',
                    ),
                    const _FeatureRow(
                      icon: Icons.waving_hand_outlined,
                      title: 'A genuine welcome',
                      body: 'A thoughtful approach to making you feel at home.',
                    ),
                    const _FeatureRow(
                      icon: Icons.coffee_outlined,
                      title: 'Room to slow down',
                      body: 'Unhurried mornings and the simple pleasure of being here.',
                    ),
                    const _FeatureRow(
                      icon: Icons.auto_awesome_outlined,
                      title: 'Comfort, considered',
                      body: 'The little touches that make all the difference.',
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'A glimpse of Santo',
                      style: context.text.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 190,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: gallery.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) => ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      width: 240,
                      child: AppImage(path: gallery[index]),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Good to know', style: context.text.headlineSmall),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: context.colors.outline),
                      ),
                      child: Column(
                        children: [
                          InfoRow(
                            label: 'Check-in',
                            value:
                                'From ${hotel?.checkInTime ?? AppContent.checkInTime}',
                          ),
                          InfoRow(
                            label: 'Check-out',
                            value:
                                'By ${hotel?.checkOutTime ?? AppContent.checkOutTime}',
                          ),
                          InfoRow(
                            label: 'Cancellation',
                            value:
                                'Free up to ${hotel?.cancellationWindowHours ?? AppContent.cancellationWindowHours} hours before check-in',
                          ),
                          InfoRow(
                            label: 'Currency',
                            value:
                                '${hotel?.currency ?? AppContent.currencyCode} · display in NGN or USD',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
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
                            child: const Text('Book a room'),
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
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: context.text.headlineSmall?.copyWith(
            color: context.colors.primary,
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: context.text.bodySmall),
      ],
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: context.colors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 19, color: context.colors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.titleSmall),
                const SizedBox(height: 2),
                Text(body, style: context.text.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
