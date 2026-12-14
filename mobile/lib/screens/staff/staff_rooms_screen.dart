import '../../core/widgets/responsive.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../models/staff.dart';
import '../../providers/app_providers.dart';

class StaffRoomsScreen extends ConsumerStatefulWidget {
  const StaffRoomsScreen({super.key});

  @override
  ConsumerState<StaffRoomsScreen> createState() => _StaffRoomsScreenState();
}

class _StaffRoomsScreenState extends ConsumerState<StaffRoomsScreen> {
  String _filter = 'ALL';

  @override
  Widget build(BuildContext context) {
    final rooms = ref.watch(staffRoomsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Room board'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(staffRoomsProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: PageBody(
        child: rooms.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => ErrorView(
            message: error.toString(),
            onRetry: () => ref.invalidate(staffRoomsProvider),
          ),
          data: (list) {
            final statuses = [
              'ALL',
              'AVAILABLE',
              'OCCUPIED',
              'CLEANING',
              'MAINTENANCE',
              'OUT_OF_SERVICE',
            ];
            final filtered = _filter == 'ALL'
                ? list
                : list.where((room) => room.status == _filter).toList();
            return Column(
              children: [
                SizedBox(
                  height: 56,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    itemCount: statuses.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 7),
                    itemBuilder: (context, index) {
                      final status = statuses[index];
                      final selected = _filter == status;
                      return ChoiceChip(
                        label: Text(
                          status == 'ALL'
                              ? 'All rooms'
                              : StatusChip(status: status).label,
                        ),
                        selected: selected,
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _filter = status),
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
                  child: RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(staffRoomsProvider);
                      await ref.read(staffRoomsProvider.future);
                    },
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final room = filtered[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _RoomTile(
                            room: room,
                            onTap: () => _openRoom(room),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _openRoom(StaffRoom room) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _RoomSheet(
        room: room,
        onTransition: (status) => _transition(room, status),
      ),
    );
  }

  Future<void> _transition(StaffRoom room, String status) async {
    try {
      await ref.read(staffRepositoryProvider).updateRoom(room.id, status);
      ref.invalidate(staffRoomsProvider);
      ref.invalidate(staffOverviewProvider);
      if (!mounted) return;
      showAppSnack(
        context,
        'Room ${room.roomNumber} is now ${StatusChip(status: status).label.toLowerCase()}.',
      );
    } on ApiException catch (error) {
      if (mounted) showAppSnack(context, error.message, error: true);
    }
  }
}

class _RoomTile extends StatelessWidget {
  const _RoomTile({required this.room, required this.onTap});

  final StaffRoom room;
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
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: context.colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Text(
                  room.roomNumber,
                  style: context.text.titleMedium?.copyWith(
                    color: context.colors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(room.roomTypeName, style: context.text.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      '${room.floor == null ? 'Ground floor' : 'Floor ${room.floor}'}'
                      '${room.notes?.isNotEmpty == true ? ' · ${room.notes}' : ''}',
                      style: context.text.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              StatusChip(status: room.status, compact: true, kind: 'room'),
              const SizedBox(width: 4),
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

class _RoomSheet extends StatelessWidget {
  const _RoomSheet({required this.room, required this.onTransition});

  final StaffRoom room;
  final Future<void> Function(String) onTransition;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Room ${room.roomNumber}',
                      style: context.text.headlineSmall,
                    ),
                    Text(
                      '${room.roomTypeName} · ${room.floor == null ? 'Ground floor' : 'Floor ${room.floor}'}',
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
              StatusChip(status: room.status, kind: 'room'),
            ],
          ),
          if (room.notes != null && room.notes!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.colors.surfaceContainerHighest.withValues(
                  alpha: 0.5,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(room.notes!, style: context.text.bodySmall),
            ),
          ],
          const SizedBox(height: 20),
          if (room.allowedTransitions.isEmpty)
            Text(
              'This room has no permitted status changes right now.',
              style: context.text.bodySmall,
            )
          else ...[
            Text('Move this room to', style: context.text.titleSmall),
            const SizedBox(height: 10),
            ...room.allowedTransitions.map(
              (status) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () async {
                      await onTransition(status);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    child: Text(
                      StatusChip(status: status).label,
                      style: context.text.labelLarge?.copyWith(
                        color: _statusColor(context, status),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Room status changes are checked against the housekeeping policy and written to the audit trail.',
            style: context.text.bodySmall,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Color _statusColor(BuildContext context, String status) {
    if (status == 'AVAILABLE') return AppColors.success;
    if (status == 'CLEANING') return AppColors.warning;
    if (status == 'MAINTENANCE' || status == 'OUT_OF_SERVICE') {
      return context.colors.error;
    }
    return context.colors.primary;
  }
}
