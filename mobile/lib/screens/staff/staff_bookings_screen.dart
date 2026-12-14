import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/responsive.dart';
import '../../models/staff.dart';
import '../../providers/app_providers.dart';
import 'staff_widgets.dart';

class StaffBookingsScreen extends ConsumerStatefulWidget {
  const StaffBookingsScreen({super.key});

  @override
  ConsumerState<StaffBookingsScreen> createState() =>
      _StaffBookingsScreenState();
}

class _StaffBookingsScreenState extends ConsumerState<StaffBookingsScreen> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  Timer? _debounce;
  final List<StaffBookingRow> _rows = [];
  String _status = 'ALL';
  int _page = 1;
  int _total = 0;
  bool _loading = false;
  bool _loadingMore = false;
  String? _error;

  static const _statuses = [
    'ALL',
    'PENDING',
    'CONFIRMED',
    'CHECKED_IN',
    'CHECKED_OUT',
    'CANCELLED',
    'NO_SHOW',
  ];

  @override
  void initState() {
    super.initState();
    _load();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 240 &&
          !_loadingMore &&
          _rows.length < _total) {
        _load(more: true);
      }
    });
    _search.addListener(() {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 400), () => _load());
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    if (more) {
      setState(() => _loadingMore = true);
    } else {
      setState(() {
        _loading = true;
        _error = null;
        _page = 1;
      });
    }
    try {
      final result = await ref
          .read(staffRepositoryProvider)
          .bookings(
            query: _search.text,
            status: _status,
            page: more ? _page + 1 : 1,
            pageSize: 25,
          );
      if (!mounted) return;
      setState(() {
        _total = result.total;
        _page = result.page;
        if (more) {
          _rows.addAll(result.rows);
        } else {
          _rows
            ..clear()
            ..addAll(result.rows);
        }
        _loading = false;
        _loadingMore = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayCurrency = ref.watch(displayCurrencyProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reservations'),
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
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search reference, guest or room',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () => _search.clear(),
                          icon: const Icon(Icons.close_rounded),
                        ),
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
                      child: ListView.builder(
                        controller: _scroll,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: _rows.isEmpty
                            ? 2
                            : _rows.length + (_loadingMore ? 1 : 0) + 1,
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                '$_total reservation${_total == 1 ? '' : 's'}',
                                style: context.text.bodySmall,
                              ),
                            );
                          }
                          if (_rows.isEmpty) {
                            return const EmptyState(
                              icon: Icons.event_busy_outlined,
                              title: 'No reservations found',
                              message:
                                  'Try a different search or status filter, '
                                  'or pull down to refresh.',
                            );
                          }
                          if (index > _rows.length) {
                            return const Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }
                          final booking = _rows[index - 1];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: StaffBookingTile(
                              booking: booking,
                              displayCurrency: displayCurrency,
                              onTap: () async {
                                await context.push(
                                  '/staff/booking/${booking.id}',
                                );
                                _load();
                              },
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
}
