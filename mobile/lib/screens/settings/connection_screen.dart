import '../../core/widgets/responsive.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_exception.dart';
import '../../core/config/content.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/loading_button.dart';
import '../../providers/app_providers.dart';

class ConnectionScreen extends ConsumerStatefulWidget {
  const ConnectionScreen({super.key});

  @override
  ConsumerState<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends ConsumerState<ConnectionScreen> {
  late final TextEditingController _controller;
  String? _version;
  bool _testing = false;
  bool _saving = false;
  bool? _reachable;
  String? _status;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(baseUrlProvider));
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() => _version = '${info.version} (${info.buildNumber})');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(baseUrlProvider.notifier).set(_controller.text);
      _controller.text = ref.read(baseUrlProvider);
      ref.invalidate(catalogProvider);
      await ref.read(catalogProvider.future);
      await ref.read(authControllerProvider.notifier).refresh();
      if (mounted) {
        setState(() {
          _saving = false;
          _reachable = true;
          _status = 'Saved. The hotel catalogue loaded from this server.';
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _reachable = false;
          _status = error.message;
        });
      }
    }
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _reachable = null;
      _status = null;
    });
    try {
      await ref.read(baseUrlProvider.notifier).set(_controller.text);
      _controller.text = ref.read(baseUrlProvider);
      final json = await ref
          .read(apiClientProvider)
          .get<Map<String, dynamic>>('/api/mobile/health');
      if (!mounted) return;
      setState(() {
        _testing = false;
        _reachable = json['ok'] == true;
        _status = json['ok'] == true
            ? 'Connected to the ${AppContent.brandName} API.'
            : 'The server replied, but the database is unavailable.';
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _testing = false;
        _reachable = false;
        _status = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(baseUrlProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Server connection')),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
          children: [
            Text('Connect the app', style: context.text.headlineMedium),
            const SizedBox(height: 8),
            Text(
              'The app talks to the existing ${AppContent.brandName} backend. Use the Android emulator address during development, or the public HTTPS address of your deployment for a phone.',
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _controller,
              keyboardType: TextInputType.url,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                labelText: 'API base URL',
                hintText: 'https://your-domain.com',
                prefixIcon: Icon(Icons.dns_outlined),
              ),
            ),
            const SizedBox(height: 8),
            Text('Current: $current', style: context.text.bodySmall),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _testing ? null : _test,
                    icon: _testing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.network_check_rounded, size: 18),
                    label: Text(_testing ? 'Testing…' : 'Test connection'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: LoadingButton(
                    label: 'Save',
                    loading: _saving,
                    expand: false,
                    onPressed: _save,
                  ),
                ),
              ],
            ),
            if (_status != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: (_reachable ?? false)
                      ? AppColors.success.withValues(alpha: 0.08)
                      : context.colors.error.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      (_reachable ?? false)
                          ? Icons.check_circle_outline_rounded
                          : Icons.error_outline_rounded,
                      size: 19,
                      color: (_reachable ?? false)
                          ? AppColors.success
                          : context.colors.error,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(_status!, style: context.text.bodySmall),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            Text('Quick addresses', style: context.text.titleMedium),
            const SizedBox(height: 8),
            _AddressHint(
              label: 'Android emulator (this computer)',
              value: 'http://10.0.2.2:3000',
              onUse: () {
                _controller.text = 'http://10.0.2.2:3000';
              },
            ),
            _AddressHint(
              label: 'This computer on Wi-Fi (real phone)',
              value: 'http://192.168.88.169:3000',
              onUse: () {
                _controller.text = 'http://192.168.88.169:3000';
              },
            ),
            _AddressHint(
              label: 'Public production deployment',
              value: 'https://your-domain.com',
              onUse: () {
                _controller.text = 'https://your-domain.com';
              },
            ),
            const SizedBox(height: 20),
            Text('How it works', style: context.text.titleMedium),
            const SizedBox(height: 8),
            Text(
              '• On the emulator, 10.0.2.2 is the host computer.\n'
              '• On a real phone, use your computer’s LAN address (for example http://192.168.1.20:3000) and start Next.js with -H 0.0.0.0, or use the public HTTPS deployment.\n'
              '• Production should always use HTTPS so the session cookie and payment pages stay protected.\n'
              '• Session cookies are stored in Android encrypted storage, never in plain preferences.',
              style: context.text.bodySmall?.copyWith(height: 1.6),
            ),
            const SizedBox(height: 22),
            TextButton.icon(
              onPressed: () async {
                await ref.read(baseUrlProvider.notifier).reset();
                _controller.text = ref.read(baseUrlProvider);
                if (mounted) {
                  setState(() => _status = 'Reset to the build default.');
                }
              },
              icon: const Icon(Icons.restore_rounded, size: 18),
              label: const Text('Reset to build default'),
            ),
            const Divider(),
            const SizedBox(height: 10),
            Text(
              '${AppContent.brandName} app ${_version ?? ''}',
              style: context.text.bodySmall,
            ),
            const SizedBox(height: 3),
            Text(
              'Default: ${AppConfig.apiBaseUrl}',
              style: context.text.bodySmall?.copyWith(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddressHint extends StatelessWidget {
  const _AddressHint({
    required this.label,
    required this.value,
    required this.onUse,
  });

  final String label;
  final String value;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onUse,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.colors.outline),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: context.text.bodySmall),
                    const SizedBox(height: 2),
                    Text(value, style: context.text.titleSmall),
                  ],
                ),
              ),
              Text(
                'USE',
                style: context.text.labelSmall?.copyWith(
                  color: context.colors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
