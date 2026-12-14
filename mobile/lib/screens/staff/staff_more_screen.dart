import '../../core/widgets/responsive.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/api_exception.dart';
import '../../core/config/content.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../models/user.dart';
import '../../providers/app_providers.dart';

class StaffMoreScreen extends ConsumerWidget {
  const StaffMoreScreen({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final currency = ref.watch(displayCurrencyProvider);
    final hotel = ref.watch(catalogProvider).value?.hotel;
    final baseUrl = ref.watch(baseUrlProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Staff account')),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: AppGradients.forest,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: Colors.white,
                    child: Text(
                      user.initials,
                      style: context.text.titleLarge?.copyWith(
                        color: const Color(0xFF173D2F),
                      ),
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          style: context.text.titleLarge?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          '${user.role == 'ADMIN' ? 'Administrator' : 'Staff'} · ${user.email}',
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
            const SizedBox(height: 18),
            _Group(
              children: [
                ListTile(
                  leading: const Icon(Icons.public_rounded),
                  title: const Text('Guest website'),
                  subtitle: const Text('Open the public booking site'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => context.go('/'),
                ),
                ListTile(
                  leading: const Icon(Icons.dns_outlined),
                  title: const Text('Server connection'),
                  subtitle: Text(Uri.tryParse(baseUrl)?.host ?? baseUrl),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/connection'),
                ),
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
                ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: const Text('Display currency'),
                  subtitle: Text(currency),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _pickCurrency(context, ref),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _Group(
              children: [
                ListTile(
                  leading: const Icon(Icons.hotel_outlined),
                  title: Text(hotel?.name ?? AppContent.brandName),
                  subtitle: Text(hotel?.address ?? AppContent.address),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/hotel'),
                ),
                ListTile(
                  leading: const Icon(Icons.support_agent_outlined),
                  title: const Text('Guest-facing contact page'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/contact'),
                ),
                ListTile(
                  leading: const Icon(Icons.admin_panel_settings_outlined),
                  title: const Text('Web admin console'),
                  subtitle: const Text('Rates, room types, users, reports'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () async {
                    final uri = Uri.parse('$baseUrl/admin');
                    final opened = await launchUrl(
                      uri,
                      mode: LaunchMode.externalApplication,
                    );
                    if (!opened && context.mounted) {
                      showAppSnack(
                        context,
                        'No browser could be opened.',
                        error: true,
                      );
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Sign out of the staff portal?'),
                    content: const Text(
                      'The staff session will end on this device.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Sign out'),
                      ),
                    ],
                  ),
                );
                if (confirmed != true) return;
                try {
                  await ref.read(authControllerProvider.notifier).logout();
                  if (context.mounted) context.go('/');
                } on ApiException catch (error) {
                  if (context.mounted) {
                    showAppSnack(context, error.message, error: true);
                  }
                }
              },
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Sign out'),
            ),
            const SizedBox(height: 18),
            Text(
              'The mobile staff portal covers the daily operations that matter on the floor: '
              'arrivals, departures, reservations, room status and payments. '
              'Deep administration — rates, room types, users, content and reports — stays on the web console.',
              style: context.text.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickTheme(BuildContext context, WidgetRef ref) async {
    final selected = await showModalBottomSheet<ThemeMode>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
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
            const SizedBox(height: 8),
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
            for (final option in const [
              ('NGN', 'Nigerian naira (₦)'),
              ('USD', 'US dollars (\$) — display only'),
            ])
              ListTile(
                leading: const Icon(Icons.payments_outlined),
                title: Text(option.$2),
                trailing: ref.watch(displayCurrencyProvider) == option.$1
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () => Navigator.pop(context, option.$1),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (selected != null) {
      await ref.read(displayCurrencyProvider.notifier).set(selected);
    }
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.colors.outline),
      ),
      child: Column(
        children: [
          for (var index = 0; index < children.length; index++) ...[
            children[index],
            if (index < children.length - 1)
              Divider(height: 1, color: context.colors.outline),
          ],
        ],
      ),
    );
  }
}
