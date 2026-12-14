import '../../core/widgets/responsive.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/content.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/loading_button.dart';
import '../../models/catalog.dart';
import '../../providers/app_providers.dart';

class ContactScreen extends ConsumerStatefulWidget {
  const ContactScreen({super.key});

  @override
  ConsumerState<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends ConsumerState<ContactScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _message = TextEditingController();
  String _subject = 'General enquiry';

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send(Hotel hotel) async {
    if (!_formKey.currentState!.validate()) return;
    if (hotel.email == null || hotel.email!.isEmpty) {
      showAppSnack(
        context,
        'The hotel email is being confirmed. Please call the hotel for now.',
        error: true,
      );
      return;
    }
    final uri = Uri(
      scheme: 'mailto',
      path: hotel.email,
      query: Uri(
        queryParameters: {
          'subject': '[$_subject] ${AppContent.brandName} enquiry',
          'body':
              'Name: ${_name.text}\nEmail: ${_email.text}\n\n${_message.text}',
        },
      ).query,
    );
    final opened = await launchUrl(uri);
    if (!mounted) return;
    if (opened) {
      showAppSnack(context, 'Your email app is ready with the message.');
      _formKey.currentState!.reset();
      _message.clear();
    } else {
      showAppSnack(
        context,
        'No email app could be opened. Please call the hotel instead.',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogProvider);
    final hotel = catalog.value?.hotel;
    return Scaffold(
      appBar: AppBar(title: const Text('Contact')),
      body: PageBody(
        child: hotel == null
            ? (catalog.hasError
                  ? ErrorView(
                      message:
                          catalog.error?.toString() ??
                          'The hotel details could not be loaded.',
                      onRetry: () => ref.invalidate(catalogProvider),
                    )
                  : const Center(child: CircularProgressIndicator()))
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
                children: [
                  Text(
                    "WE'D LOVE TO HEAR FROM YOU",
                    style: context.text.labelSmall?.copyWith(
                      color: AppColors.gold,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Every stay starts with hello.',
                    style: context.text.displaySmall,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'A question, a special occasion, or a little help planning your stay.',
                    style: context.text.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 22),
                  _ContactTile(
                    icon: Icons.location_on_outlined,
                    title: 'Find us',
                    value: hotel.address,
                    onTap: () => _openMaps(hotel),
                  ),
                  _ContactTile(
                    icon: Icons.mail_outline_rounded,
                    title: 'Write to us',
                    value: hotel.email ?? AppContent.emailPending,
                    onTap: hotel.email == null
                        ? null
                        : () => launchUrl(
                            Uri(scheme: 'mailto', path: hotel.email),
                          ),
                  ),
                  _ContactTile(
                    icon: Icons.phone_outlined,
                    title: 'Give us a call',
                    value: hotel.phone ?? AppContent.phonePending,
                    onTap: hotel.phone == null
                        ? null
                        : () =>
                              launchUrl(Uri(scheme: 'tel', path: hotel.phone)),
                  ),
                  const SizedBox(height: 24),
                  if (hotel.email != null && hotel.email!.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: context.colors.outline),
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'A little note for our team',
                              style: context.text.titleLarge,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'This opens your email app with the message ready to send.',
                              style: context.text.bodySmall,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _name,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: 'Your name *',
                              ),
                              validator: (value) =>
                                  Validators.required(value, 'Your name'),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Email address *',
                              ),
                              validator: Validators.email,
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: _subject,
                              decoration: const InputDecoration(
                                labelText: "What's on your mind?",
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'General enquiry',
                                  child: Text('General enquiry'),
                                ),
                                DropdownMenuItem(
                                  value: 'Booking assistance',
                                  child: Text('Booking assistance'),
                                ),
                                DropdownMenuItem(
                                  value: 'Special occasion',
                                  child: Text('Special occasion'),
                                ),
                                DropdownMenuItem(
                                  value: 'Accessibility',
                                  child: Text('Accessibility'),
                                ),
                              ],
                              onChanged: (value) =>
                                  setState(() => _subject = value ?? _subject),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _message,
                              maxLines: 4,
                              maxLength: 800,
                              textCapitalization: TextCapitalization.sentences,
                              decoration: const InputDecoration(
                                labelText: 'Your message *',
                                alignLabelWithHint: true,
                              ),
                              validator: (value) =>
                                  Validators.required(value, 'Your message'),
                            ),
                            const SizedBox(height: 4),
                            LoadingButton(
                              label: 'Send message',
                              icon: Icons.send_rounded,
                              onPressed: () => _send(hotel),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: context.colors.surfaceContainerHighest
                            .withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        'Our email address is being confirmed. Please call the hotel for now — our team will be glad to help.',
                        style: context.text.bodySmall,
                      ),
                    ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: AppGradients.forest,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'GOOD TO KNOW',
                          style: context.text.labelSmall?.copyWith(
                            color: AppColors.goldSoft,
                            letterSpacing: 1.6,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _PolicyLine(
                          icon: Icons.login_rounded,
                          label: 'Check-in from ${hotel.checkInTime}',
                        ),
                        _PolicyLine(
                          icon: Icons.logout_rounded,
                          label: 'Check-out by ${hotel.checkOutTime}',
                        ),
                        _PolicyLine(
                          icon: Icons.event_available_outlined,
                          label:
                              'Free cancellation up to ${hotel.cancellationWindowHours} hours before check-in',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    onPressed: () => _openMaps(hotel),
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: const Text('Open directions'),
                  ),
                ],
              ),
      ),
    );
  }

  Future<void> _openMaps(Hotel hotel) async {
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

class _ContactTile extends StatelessWidget {
  const _ContactTile({
    required this.icon,
    required this.title,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.colors.outline),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: context.colors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 20, color: context.colors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.text.titleSmall),
                    const SizedBox(height: 2),
                    Text(value, style: context.text.bodySmall),
                  ],
                ),
              ),
              if (onTap != null)
                Icon(
                  Icons.chevron_right_rounded,
                  color: context.colors.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PolicyLine extends StatelessWidget {
  const _PolicyLine({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Icon(icon, size: 17, color: AppColors.goldSoft),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              style: context.text.bodySmall?.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
