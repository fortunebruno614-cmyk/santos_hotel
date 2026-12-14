import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/responsive.dart';
import '../../models/staff.dart';
import '../../providers/app_providers.dart';

class StaffPaymentsScreen extends ConsumerStatefulWidget {
  const StaffPaymentsScreen({super.key});

  @override
  ConsumerState<StaffPaymentsScreen> createState() =>
      _StaffPaymentsScreenState();
}

class _StaffPaymentsScreenState extends ConsumerState<StaffPaymentsScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<StaffPaymentRow> _rows = [];
  String _status = 'ALL';
  bool _loading = true;
  String? _error;

  static const _statuses = [
    'ALL',
    'PENDING',
    'PAID',
    'REFUNDED',
    'PARTIALLY_REFUNDED',
  ];

  @override
  void initState() {
    super.initState();
    _load();
    _search.addListener(() {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 400), _load);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(staffRepositoryProvider)
          .payments(reference: _search.text, status: _status, pageSize: 50);
      if (!mounted) return;
      setState(() {
        _rows = result.rows;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayCurrency = ref.watch(displayCurrencyProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payments'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: PageBody(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: TextField(
                controller: _search,
                decoration: const InputDecoration(
                  hintText: 'Search booking reference',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            SizedBox(
              height: 54,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                itemCount: _statuses.length,
                separatorBuilder: (_, _) => const SizedBox(width: 7),
                itemBuilder: (context, index) {
                  final status = _statuses[index];
                  final selected = _status == status;
                  return ChoiceChip(
                    label: Text(
                      status == 'ALL'
                          ? 'All'
                          : StatusChip(status: status).label,
                    ),
                    selected: selected,
                    showCheckmark: false,
                    onSelected: (_) {
                      setState(() => _status = status);
                      _load();
                    },
                    labelStyle: context.text.labelSmall?.copyWith(
                      color: selected
                          ? context.colors.onPrimary
                          : context.colors.onSurface,
                      letterSpacing: 0,
                    ),
                    selectedColor: context.colors.primary,
                    backgroundColor: context.colors.surface,
                    side: BorderSide(color: context.colors.outline),
                  );
                },
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? ErrorView(message: _error!, onRetry: _load)
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: _rows.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                              children: const [
                                EmptyState(
                                  icon: Icons.receipt_long_outlined,
                                  title: 'No payments yet',
                                  message:
                                      'Payments taken at reception will '
                                      'appear here. Pull down to refresh.',
                                ),
                              ],
                            )
                          : ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                              itemCount: _rows.length,
                              itemBuilder: (context, index) {
                                final row = _rows[index];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: _PaymentTile(
                                    row: row,
                                    displayCurrency: displayCurrency,
                                    onTap: () => _openPayment(row),
                                  ),
                                );
                              },
                            ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openPayment(StaffPaymentRow payment) async {
    final outerContext = context;
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Payment ${payment.providerReference ?? payment.id.substring(0, 8)}',
                    style: context.text.headlineSmall,
                  ),
                ),
                StatusChip(status: payment.status, kind: 'payment'),
              ],
            ),
            const SizedBox(height: 14),
            InfoRow(label: 'Guest', value: payment.guestName),
            InfoRow(label: 'Booking', value: payment.bookingReference),
            InfoRow(
              label: 'Amount',
              value: Money.format(payment.amount, currency: payment.currency),
              strong: true,
            ),
            InfoRow(
              label: 'Refunded',
              value: Money.format(
                payment.refundedAmount,
                currency: payment.currency,
              ),
            ),
            InfoRow(label: 'Provider', value: payment.provider),
            if (payment.paidAt != null)
              InfoRow(label: 'Paid', value: payment.paidAt!.substring(0, 10)),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.pop(context);
                  outerContext.push('/staff/booking/${payment.bookingId}');
                },
                child: const Text('Open reservation'),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({
    required this.row,
    required this.displayCurrency,
    required this.onTap,
  });

  final StaffPaymentRow row;
  final String displayCurrency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: context.colors.outline),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: context.colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.payments_outlined,
                  size: 20,
                  color: context.colors.primary,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(row.guestName, style: context.text.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      '${row.bookingReference} · ${row.provider}',
                      style: context.text.bodySmall?.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    Money.format(
                      row.amount,
                      currency: row.currency,
                      display: displayCurrency,
                    ),
                    style: context.text.titleSmall?.copyWith(
                      color: context.colors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  StatusChip(
                    status: row.status,
                    compact: true,
                    kind: 'payment',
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
