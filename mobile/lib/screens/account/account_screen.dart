import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/content.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/responsive.dart';
import '../../models/user.dart';
import '../../providers/app_providers.dart';
import 'booking_card.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    return Scaffold(
      body: PageBody(
        child: auth.when(
          loading: () => const _AccountSkeleton(),
          error: (error, _) => ErrorView(
            message: error.toString(),
            onRetry: () => ref.read(authControllerProvider.notifier).refresh(),
          ),
          data: (user) =>
              user == null ? const _SignedOut() : _SignedIn(user: user),
        ),
      ),
    );
  }
}

class _SignedOut extends StatelessWidget {
  const _SignedOut();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 36),
        children: [
          const BrandMark(compact: true),
          const SizedBox(height: 30),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: AppGradients.forest,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MY SANTO',
                  style: context.text.labelSmall?.copyWith(
                    color: AppColors.goldSoft,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Your stays, all in one place.',
                  style: context.text.displaySmall?.copyWith(
                    color: Colors.white,
                    fontSize: 33,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Sign in to view reservations, keep your details close and make your next stay effortless.',
                  style: context.text.bodyMedium?.copyWith(
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: () => context.push('/login'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.forest,
                  ),
                  child: const Text('Sign in'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => context.push('/signup'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.goldSoft,
                  ),
                  child: const Text('Create an account'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          _Feature(
            icon: Icons.calendar_month_outlined,
            title: 'Every reservation, together',
            body: 'Upcoming and past stays, with the details that matter.',
          ),
          _Feature(
            icon: Icons.credit_card_outlined,
            title: 'Pay securely',
            body:
                'Complete payment through the hotel’s secure payment provider.',
          ),
          _Feature(
            icon: Icons.support_agent_outlined,
            title: 'A real welcome',
            body: 'Contact the hotel directly for special requests or changes.',
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => context.go('/rooms'),
            icon: const Icon(Icons.search_rounded),
            label: const Text('Browse rooms without signing in'),
          ),
          const SizedBox(height: 18),
          _StaffLink(onTap: () => context.push('/staff')),
          const SizedBox(height: 18),
          const _Preferences(),
        ],
      ),
    );
  }
}

class _SignedIn extends ConsumerWidget {
  const _SignedIn({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookings = ref.watch(myBookingsProvider);
    final displayCurrency = ref.watch(displayCurrencyProvider);
    final hotelCurrency =
        ref.watch(catalogProvider).value?.hotel.currency ?? 'NGN';
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myBookingsProvider);
          await ref.read(myBookingsProvider.future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
          children: [
            Row(
              children: [
                const BrandMark(compact: true, showHotel: false),
                const Spacer(),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: () => ref.invalidate(myBookingsProvider),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: context.colors.outline),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 27,
                    backgroundColor: context.colors.primary,
                    child: Text(
                      user.initials,
                      style: context.text.titleLarge?.copyWith(
                        color: context.colors.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome back, ${user.firstName ?? user.name.split(' ').first}.',
                          style: context.text.headlineSmall,
                        ),
                        const SizedBox(height: 3),
                        Text(user.email, style: context.text.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (user.isStaff) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.forest,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.badge_outlined, color: Colors.white),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        'Signed in as ${user.role == 'ADMIN' ? 'an administrator' : 'staff'}.',
                        style: context.text.bodySmall?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.push('/staff'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.goldSoft,
                      ),
                      child: const Text('Staff portal'),
                    ),
                  ],
                ),
              ),
            ],
            if (user.isGuest) ...[
              const SizedBox(height: 24),
              SectionHeader(
                eyebrow: 'Your stays',
                title: 'Upcoming reservations',
                actionLabel: 'View all',
                onAction: () => context.push('/bookings'),
              ),
              const SizedBox(height: 12),
              bookings.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: SkeletonBox(height: 130, radius: 16),
                ),
                error: (error, _) => Text(
                  error.toString(),
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.error,
                  ),
                ),
                data: (list) {
                  final upcoming = list
                      .where(
                        (booking) =>
                            DateTime.tryParse(booking.checkOut)
                                ?.isBefore(Dates.today()) ==
                            false,
                      )
                      .toList();
                  if (upcoming.isEmpty) {
                    return _EmptyStays();
                  }
                  return Column(
                    children: [
                      for (final booking in upcoming.take(2)) ...[
                        BookingCard(
                          booking: booking,
                          currency: hotelCurrency,
                          displayCurrency: displayCurrency,
                          onTap: () => context.push(
                            '/booking/${booking.bookingReference}',
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),
              _QuickActions(),
            ],
            const SizedBox(height: 24),
            const _Preferences(),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Sign out?'),
                    content: const Text(
                      'You can sign back in at any time to see your reservations.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Stay signed in'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Sign out'),
                      ),
                    ],
                  ),
                );
                if (confirmed != true || !context.mounted) return;
                await ref.read(authControllerProvider.notifier).logout();
                if (context.mounted) context.go('/');
              },
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Sign out'),
            ),
            const SizedBox(height: 18),
            Center(
              child: Text(
                '${AppContent.brandName} · A considered stay',
                style: context.text.bodySmall?.copyWith(fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyStays extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.wb_sunny_outlined, color: AppColors.gold, size: 26),
          const SizedBox(height: 10),
          Text('No upcoming stays yet.', style: context.text.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Your next Santo moment is waiting to be planned.',
            style: context.text.bodySmall,
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () => context.go('/rooms'),
            child: const Text('Explore rooms'),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final actions = [
      (Icons.search_rounded, 'Book a stay', () => context.go('/rooms')),
      (Icons.local_offer_outlined, 'Offers', () => context.go('/offers')),
      (Icons.phone_outlined, 'Contact', () => context.push('/contact')),
      (Icons.info_outline_rounded, 'The hotel', () => context.push('/hotel')),
    ];
    return Row(
      children: [
        for (final action in actions)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                onTap: action.$3,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: context.colors.surface,
                    border: Border.all(color: context.colors.outline),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Icon(action.$1, size: 20, color: context.colors.primary),
                      const SizedBox(height: 6),
                      Text(
                        action.$2,
                        textAlign: TextAlign.center,
                        style: context.text.labelSmall?.copyWith(
                          letterSpacing: 0,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Preferences extends ConsumerWidget {
  const _Preferences();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final currency = ref.watch(displayCurrencyProvider);
    final baseUrl = ref.watch(baseUrlProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'PREFERENCES',
          style: context.text.labelSmall?.copyWith(letterSpacing: 1.8),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.colors.outline),
          ),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.dark_mode_outlined),
                title: const Text('Appearance'),
                subtitle: Text(switch (themeMode) {
                  ThemeMode.light => 'Light',
                  ThemeMode.dark => 'Dark',
                  ThemeMode.system => 'Follow system',
                }),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _pickTheme(context, ref),
              ),
              Divider(height: 1, color: context.colors.outline),
              ListTile(
                leading: const Icon(Icons.payments_outlined),
                title: const Text('Display currency'),
                subtitle: Text(
                  currency == 'USD'
                      ? 'US dollars (display only)'
                      : 'Nigerian naira',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _pickCurrency(context, ref),
              ),
              Divider(height: 1, color: context.colors.outline),
              ListTile(
                leading: const Icon(Icons.dns_outlined),
                title: const Text('Server connection'),
                subtitle: Text(
                  Uri.tryParse(baseUrl)?.host ?? baseUrl,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/connection'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pickTheme(BuildContext context, WidgetRef ref) async {
    final selected = await showModalBottomSheet<ThemeMode>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Appearance'),
            ),
            for (final option in const [
              (
                ThemeMode.system,
                'Follow system',
                Icons.brightness_auto_outlined,
              ),
              (ThemeMode.light, 'Light', Icons.light_mode_outlined),
              (ThemeMode.dark, 'Dark', Icons.dark_mode_outlined),
            ])
              ListTile(
                leading: Icon(option.$3),
                title: Text(option.$2),
                trailing: ref.watch(themeModeProvider) == option.$1
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () => Navigator.pop(context, option.$1),
              ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
    if (selected != null) {
      await ref.read(themeModeProvider.notifier).set(selected);
    }
  }

  Future<void> _pickCurrency(BuildContext context, WidgetRef ref) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Display currency'),
            ),
            for (final option in const [
              ('NGN', 'Nigerian naira (₦)'),
              ('USD', 'US dollars (\$) — display only'),
            ])
              ListTile(
                leading: Icon(
                  option.$1 == 'NGN'
                      ? Icons.currency_exchange_rounded
                      : Icons.attach_money_rounded,
                ),
                title: Text(option.$2),
                trailing: ref.watch(displayCurrencyProvider) == option.$1
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () => Navigator.pop(context, option.$1),
              ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
    if (selected != null) {
      await ref.read(displayCurrencyProvider.notifier).set(selected);
    }
  }
}

class _Feature extends StatelessWidget {
  const _Feature({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: context.colors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: context.colors.primary, size: 21),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.titleSmall),
                const SizedBox(height: 3),
                Text(body, style: context.text.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StaffLink extends StatelessWidget {
  const _StaffLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: context.colors.outline),
      ),
      leading: const Icon(Icons.badge_outlined),
      title: const Text('Santo staff portal'),
      subtitle: const Text('Arrivals, rooms, reservations and payments'),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}

class _AccountSkeleton extends StatelessWidget {
  const _AccountSkeleton();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            SkeletonBox(width: 120, height: 28),
            SizedBox(height: 26),
            SkeletonBox(height: 120, radius: 18),
            SizedBox(height: 18),
            SkeletonBox(height: 130, radius: 18),
            SizedBox(height: 18),
            SkeletonBox(height: 60, radius: 14),
          ],
        ),
      ),
    );
  }
}
