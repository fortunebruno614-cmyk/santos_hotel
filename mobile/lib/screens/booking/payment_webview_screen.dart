import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/app_providers.dart';

class PaymentWebViewScreen extends ConsumerStatefulWidget {
  const PaymentWebViewScreen({
    super.key,
    required this.reference,
    this.bookingId,
    this.externalUrl,
  });

  final String reference;
  final String? bookingId;
  final String? externalUrl;

  @override
  ConsumerState<PaymentWebViewScreen> createState() =>
      _PaymentWebViewScreenState();
}

class _PaymentWebViewScreenState extends ConsumerState<PaymentWebViewScreen> {
  WebViewController? _controller;
  bool _loading = true;
  bool _completed = false;
  int _progress = 0;
  String? _error;
  Uri? _externalUri;
  bool _externalLaunchFailed = false;

  /// webview_flutter only ships an Android implementation here. Windows opens
  /// the hosted checkout in the default browser and asks the guest to confirm.
  bool get _supportsEmbeddedWebView => Platform.isAndroid;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final scaffoldColor = Theme.of(context).scaffoldBackgroundColor;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(bookingRepositoryProvider);
      final api = ref.read(apiClientProvider);
      String? url = widget.externalUrl;

      if (url == null) {
        var id = widget.bookingId;
        if (id == null || id.isEmpty) {
          final envelope = await repo.reservation(widget.reference);
          if (envelope.booking.isPaid) {
            _finish();
            return;
          }
          id = envelope.booking.id;
        }
        final initiated = await repo.initiatePayment(id);
        if (initiated.checkoutPath.isEmpty) {
          throw ApiException(
            message: 'The payment provider did not return a checkout page.',
            code: 'payment_unavailable',
          );
        }
        url = initiated.checkoutPath;
      }

      final uri = api.resolve(url);

      if (!_supportsEmbeddedWebView) {
        _externalUri = uri;
        await _openExternal(uri);
        if (!mounted) return;
        setState(() => _loading = false);
        return;
      }

      await _seedWebViewCookies(uri);

      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(scaffoldColor)
        ..setNavigationDelegate(
          NavigationDelegate(
            onProgress: (progress) {
              if (mounted) setState(() => _progress = progress);
            },
            onPageStarted: (_) {
              if (mounted) setState(() => _loading = true);
            },
            onPageFinished: (_) {
              if (mounted) setState(() => _loading = false);
            },
            onWebResourceError: (error) {
              if (!mounted || error.isForMainFrame == false) return;
              setState(() {
                _loading = false;
                _error = 'The payment page could not be loaded. Check your connection and try again.';
              });
            },
            onNavigationRequest: (request) {
              final target = Uri.tryParse(request.url);
              if (target != null &&
                  (target.path.contains('/booking/confirmation') ||
                      target.queryParameters.containsKey('trxref') &&
                          target.path.contains('callback'))) {
                _finish();
                return NavigationDecision.prevent;
              }
              return NavigationDecision.navigate;
            },
          ),
        );
      await controller.loadRequest(uri);
      if (!mounted) return;
      setState(() {
        _controller = controller;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    } on SocketException {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'No internet connection. Please try again.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'The payment page could not be opened.';
      });
    }
  }

  Future<void> _openExternal(Uri uri) async {
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!mounted) return;
      setState(() => _externalLaunchFailed = !opened);
    } catch (_) {
      if (!mounted) return;
      setState(() => _externalLaunchFailed = true);
    }
  }

  Future<void> _seedWebViewCookies(Uri checkoutUri) async {
    // Seed cookies for the payment host *and* for the Santo backend. Real
    // gateways redirect back to our own callback URL, and that request needs
    // the session / booking-claim cookie to render the confirmation page.
    final backendUri = ref.read(apiClientProvider).resolve('/');
    final manager = WebViewCookieManager();
    final hosts = <String>{checkoutUri.host, backendUri.host};
    for (final host in hosts) {
      final cookieUri = Uri(
        scheme: host == backendUri.host
            ? backendUri.scheme
            : checkoutUri.scheme,
        host: host,
      );
      final cookies = await ref.read(cookieJarProvider).cookiesFor(cookieUri);
      for (final cookie in cookies) {
        await manager.setCookie(
          WebViewCookie(
            name: cookie.name,
            value: cookie.value,
            domain: host,
            path: '/',
          ),
        );
      }
    }
  }

  void _finish() {
    if (_completed || !mounted) return;
    _completed = true;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && !_completed) {
          // The confirmation screen refreshes its reservation on return, so an
          // abandoned payment simply shows the latest status.
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              const Icon(Icons.lock_outline_rounded, size: 18),
              const SizedBox(width: 7),
              const Text('Secure payment'),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Close',
              onPressed: () => Navigator.of(context).pop(false),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
          bottom: _progress > 0 && _progress < 100
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(2),
                  child: LinearProgressIndicator(value: _progress / 100),
                )
              : null,
        ),
        body: _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.credit_card_off_outlined,
                        size: 40,
                        color: context.colors.error,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: context.text.bodyMedium,
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: _start,
                        child: const Text('Try again'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Back to reservation'),
                      ),
                    ],
                  ),
                ),
              )
            : _externalUri != null
            ? Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(28),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.open_in_new_rounded,
                          size: 40,
                          color: context.colors.primary,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Complete your payment',
                          textAlign: TextAlign.center,
                          style: context.text.titleLarge,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Your browser is opening the secure checkout page. '
                          'Finish the payment there, then come back to this '
                          'screen and tap below to check the result.',
                          textAlign: TextAlign.center,
                          style: context.text.bodyMedium,
                        ),
                        if (_externalLaunchFailed) ...[
                          const SizedBox(height: 12),
                          Text(
                            'We could not open your browser automatically. '
                            'Copy this link into any browser:',
                            textAlign: TextAlign.center,
                            style: context.text.bodySmall,
                          ),
                          const SizedBox(height: 8),
                          SelectableText(
                            _externalUri.toString(),
                            textAlign: TextAlign.center,
                            style: context.text.bodySmall,
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: () => _openExternal(_externalUri!),
                          icon: const Icon(Icons.open_in_new_rounded, size: 18),
                          label: const Text('Open checkout page'),
                        ),
                        const SizedBox(height: 8),
                        FilledButton(
                          onPressed: _start,
                          child: const Text('I have paid — check status'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          child: const Text('Back to reservation'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : Stack(
                children: [
                  if (_controller != null)
                    WebViewWidget(controller: _controller!),
                  if (_loading)
                    const Center(child: CircularProgressIndicator()),
                ],
              ),
      ),
    );
  }
}
