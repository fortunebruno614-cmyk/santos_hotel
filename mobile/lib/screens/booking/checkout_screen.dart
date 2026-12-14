import '../../core/widgets/responsive.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/loading_button.dart';
import '../../models/booking.dart';
import '../../providers/app_providers.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({
    super.key,
    required this.checkIn,
    required this.checkOut,
    required this.adults,
    required this.children,
    required this.roomIds,
    this.promotionCode,
  });

  final String checkIn;
  final String checkOut;
  final int adults;
  final int children;
  final List<String> roomIds;
  final String? promotionCode;

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _idType = TextEditingController();
  final _idNumber = TextEditingController();
  final _notes = TextEditingController();
  final _promotion = TextEditingController();

  QuoteResult? _quote;
  String? _quoteError;
  bool _loadingQuote = true;
  bool _submitting = false;
  bool _accepted = false;
  int _step = 0;
  bool _prefilled = false;

  late final StayQuery _stay = StayQuery(
    checkIn: widget.checkIn,
    checkOut: widget.checkOut,
    adults: widget.adults,
    children: widget.children,
    rooms: widget.roomIds.length,
  );

  @override
  void initState() {
    super.initState();
    _promotion.text = widget.promotionCode ?? '';
    _loadQuote();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefill());
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _phone.dispose();
    _idType.dispose();
    _idNumber.dispose();
    _notes.dispose();
    _promotion.dispose();
    super.dispose();
  }

  Future<void> _loadQuote() async {
    setState(() {
      _loadingQuote = true;
      _quoteError = null;
    });
    try {
      final quote = await ref
          .read(catalogRepositoryProvider)
          .quote(
            stay: _stay,
            roomIds: widget.roomIds,
            promotionCode: _promotion.text.trim().isEmpty
                ? null
                : _promotion.text.trim(),
          );
      if (!mounted) return;
      setState(() {
        _quote = quote;
        _loadingQuote = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        if (_quote == null) _quoteError = error.message;
        _loadingQuote = false;
      });
      if (_quote != null) {
        showAppSnack(context, error.message, error: true);
      }
    }
  }

  void _prefill() {
    if (_prefilled) return;
    final user = ref.read(authControllerProvider).value;
    if (user != null && user.isGuest) {
      _firstName.text = user.firstName ?? user.name.split(' ').first;
      _lastName.text =
          user.lastName ??
          (user.name.split(' ').length > 1 ? user.name.split(' ').last : '');
      _email.text = user.email;
      _prefilled = true;
    }
  }

  Future<void> _submit() async {
    if (_quote == null || _submitting) return;
    if (!_accepted) {
      showAppSnack(
        context,
        'Please accept the reservation terms before continuing.',
        error: true,
      );
      return;
    }
    if (!_formKey.currentState!.validate()) {
      setState(() => _step = 0);
      return;
    }
    setState(() => _submitting = true);
    try {
      final created = await ref
          .read(bookingRepositoryProvider)
          .createBooking(
            hotelId: ref.read(catalogProvider).requireValue.hotel.id,
            stay: _stay,
            roomIds: widget.roomIds,
            firstName: _firstName.text,
            lastName: _lastName.text,
            email: _email.text,
            phone: _phone.text,
            idType: _idType.text,
            idNumber: _idNumber.text,
            notes: _notes.text,
            promotionCode: _promotion.text,
            expectedTotal: _quote!.breakdown.total,
          );
      ref.invalidate(myBookingsProvider);
      if (!mounted) return;
      context.go('/confirmation/${created.bookingReference}');
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.fieldErrors.isNotEmpty) {
        final values = error.fieldErrors.values;
        final first = values.isEmpty ? null : values.first;
        if (first != null && first.isNotEmpty) {
          showAppSnack(context, first.first, error: true);
        } else {
          showAppSnack(context, error.message, error: true);
        }
      } else {
        showAppSnack(context, error.message, error: true);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authControllerProvider, (previous, next) {
      if (next.value != null) _prefill();
    });
    final displayCurrency = ref.watch(displayCurrencyProvider);
    final quote = _quote;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/rooms'),
        ),
        title: const Text('Reserve your stay'),
      ),
      body: PageBody(
        child: _loadingQuote
            ? const Center(child: CircularProgressIndicator())
            : quote == null
            ? ErrorView(
                message: _quoteError ?? 'This stay could not be priced.',
                onRetry: _loadQuote,
                icon: Icons.event_busy_outlined,
              )
            : Form(
                key: _formKey,
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          20,
                          8,
                          20,
                          MediaQuery.viewInsetsOf(context).bottom + 20,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Steps(step: _step),
                            const SizedBox(height: 18),
                            if (_step == 0)
                              _guestStep(context, quote)
                            else
                              _reviewStep(context, quote, displayCurrency),
                          ],
                        ),
                      ),
                    ),
                    _bottomBar(context, quote, displayCurrency),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _guestStep(BuildContext context, QuoteResult quote) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionCard(
          title: 'Guest details',
          subtitle: 'Your details are used only to manage this reservation.',
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _firstName,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.givenName],
                      decoration: const InputDecoration(
                        labelText: 'First name *',
                      ),
                      validator: (value) =>
                          Validators.required(value, 'First name'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _lastName,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.familyName],
                      decoration: const InputDecoration(
                        labelText: 'Last name *',
                      ),
                      validator: (value) =>
                          Validators.required(value, 'Last name'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(labelText: 'Email address *'),
                validator: Validators.email,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.telephoneNumber],
                decoration: const InputDecoration(labelText: 'Phone number'),
                validator: Validators.phone,
              ),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Identification (optional)',
                  style: context.text.titleSmall,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _idType,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'ID type',
                        hintText: 'Passport / national ID',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _idNumber,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'ID number'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notes,
                maxLines: 3,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Special requests',
                  hintText: 'Anything we can prepare for your arrival?',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'Promotion',
          subtitle: 'Have a code? We will apply it to this stay.',
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _promotion,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Promotion code',
                    hintText: 'STAY10',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: OutlinedButton(
                  onPressed: _loadingQuote ? null : _loadQuote,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 52),
                  ),
                  child: const Text('Apply'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _SummaryCard(
          quote: quote,
          currency: quote.currency,
          displayCurrency: ref.watch(displayCurrencyProvider),
          showRows: true,
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.shield_outlined,
                color: AppColors.success,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Secure reservation. Free cancellation up to '
                  '${quote.cancellationWindowHours}h before check-in. '
                  'Payment is taken after your reservation is confirmed.',
                  style: context.text.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _reviewStep(
    BuildContext context,
    QuoteResult quote,
    String displayCurrency,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionCard(
          title: 'Review your details',
          subtitle: 'One last look before we hold your rooms.',
          trailing: TextButton(
            onPressed: () => setState(() => _step = 0),
            child: const Text('Edit'),
          ),
          child: Column(
            children: [
              InfoRow(
                label: 'Guest name',
                value: '${_firstName.text} ${_lastName.text}'.trim(),
              ),
              InfoRow(label: 'Email', value: _email.text),
              if (_phone.text.trim().isNotEmpty)
                InfoRow(label: 'Phone', value: _phone.text),
              InfoRow(
                label: 'Stay',
                value:
                    '${Dates.display(_stay.checkIn)} → ${Dates.display(_stay.checkOut)}',
              ),
              InfoRow(
                label: 'Party',
                value:
                    '${_stay.adults} adults'
                    '${_stay.children > 0 ? ', ${_stay.children} children' : ''}'
                    ' · ${_stay.rooms} room${_stay.rooms == 1 ? '' : 's'}',
              ),
              if (_notes.text.trim().isNotEmpty)
                InfoRow(label: 'Requests', value: _notes.text.trim()),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _SummaryCard(
          quote: quote,
          currency: quote.currency,
          displayCurrency: displayCurrency,
          showRows: true,
        ),
        const SizedBox(height: 14),
        InkWell(
          onTap: () => setState(() => _accepted = !_accepted),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: _accepted,
                  onChanged: (value) =>
                      setState(() => _accepted = value ?? false),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      'I agree to the reservation terms, check-in at '
                      '${quote.checkInTime} and check-out by ${quote.checkOutTime}. '
                      'I understand my rooms are held as a pending reservation until payment.',
                      style: context.text.bodySmall,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _bottomBar(
    BuildContext context,
    QuoteResult quote,
    String displayCurrency,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.colors.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('TOTAL', style: context.text.labelSmall),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      Money.format(
                        quote.breakdown.total,
                        currency: quote.currency,
                        display: displayCurrency,
                      ),
                      style: context.text.titleLarge?.copyWith(
                        color: context.colors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              flex: 5,
              child: LoadingButton(
                label: _step == 0 ? 'Review stay' : 'Complete reservation',
                loading: _submitting,
                icon: Icons.arrow_forward_rounded,
                onPressed: () {
                  if (_step == 0) {
                    if (_formKey.currentState!.validate()) {
                      setState(() => _step = 1);
                    }
                  } else {
                    _submit();
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    const labels = ['Guest details', 'Review booking'];
    return Row(
      children: [
        for (var index = 0; index < labels.length; index++) ...[
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: index <= step
                        ? context.colors.primary
                        : context.colors.surfaceContainerHighest,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: index < step
                      ? Icon(
                          Icons.check_rounded,
                          size: 15,
                          color: context.colors.onPrimary,
                        )
                      : Text(
                          '${index + 1}',
                          style: context.text.labelSmall?.copyWith(
                            color: index <= step
                                ? context.colors.onPrimary
                                : context.colors.onSurfaceVariant,
                            letterSpacing: 0,
                          ),
                        ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    labels[index],
                    style: context.text.labelMedium?.copyWith(
                      color: index <= step
                          ? context.colors.onSurface
                          : context.colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (index < labels.length - 1)
            Container(
              width: 24,
              height: 1,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              color: context.colors.outline,
            ),
        ],
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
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
              Expanded(child: Text(title, style: context.text.titleLarge)),
              trailing ?? const SizedBox.shrink(),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(subtitle!, style: context.text.bodySmall),
          ],
          const SizedBox(height: 15),
          child,
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.quote,
    required this.currency,
    required this.displayCurrency,
    this.showRows = false,
  });

  final QuoteResult quote;
  final String currency;
  final String displayCurrency;
  final bool showRows;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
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
              Expanded(
                child: Text('Your stay', style: context.text.titleLarge),
              ),
              AppPill(
                label: Dates.nightsLabel(quote.nights),
                icon: Icons.nightlight_outlined,
              ),
            ],
          ),
          const SizedBox(height: 12),
          InfoRow(
            label: 'Dates',
            value:
                '${Dates.display(quote.checkIn)} → ${Dates.display(quote.checkOut)}',
          ),
          InfoRow(
            label: 'Guests',
            value:
                '${quote.adults} adults'
                '${quote.children > 0 ? ', ${quote.children} children' : ''}',
          ),
          const Divider(height: 22),
          if (showRows)
            ...quote.lines.map(
              (line) => InfoRow(
                label: '${line.roomTypeName} · Room ${line.roomNumber}',
                value: Money.format(
                  line.roomTotal,
                  currency: currency,
                  display: displayCurrency,
                ),
              ),
            ),
          if (NumberParser.parse(quote.breakdown.discount) > 0)
            InfoRow(
              label:
                  'Discount${quote.promotion != null ? ' (${quote.promotion!.code})' : ''}',
              value:
                  '−${Money.format(quote.breakdown.discount, currency: currency, display: displayCurrency)}',
              valueColor: AppColors.success,
            ),
          InfoRow(
            label: 'Taxes',
            value: Money.format(
              quote.breakdown.taxes,
              currency: currency,
              display: displayCurrency,
            ),
          ),
          InfoRow(
            label: 'Service fee',
            value: Money.format(
              quote.breakdown.fees,
              currency: currency,
              display: displayCurrency,
            ),
          ),
          const Divider(height: 22),
          InfoRow(
            label: 'Total',
            value: Money.format(
              quote.breakdown.total,
              currency: currency,
              display: displayCurrency,
            ),
            strong: true,
            valueColor: context.colors.primary,
          ),
        ],
      ),
    );
  }
}

class NumberParser {
  const NumberParser._();

  static double parse(String value) => double.tryParse(value) ?? 0;
}
