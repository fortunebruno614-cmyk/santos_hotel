import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../models/booking.dart';
import '../../models/catalog.dart';
import 'loading_button.dart';

Future<StayQuery?> showStaySearchSheet(
  BuildContext context, {
  required StayQuery initial,
  Hotel? hotel,
}) {
  return showModalBottomSheet<StayQuery>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _StaySearchSheet(initial: initial, hotel: hotel),
  );
}

class _StaySearchSheet extends StatefulWidget {
  const _StaySearchSheet({required this.initial, this.hotel});

  final StayQuery initial;
  final Hotel? hotel;

  @override
  State<_StaySearchSheet> createState() => _StaySearchSheetState();
}

class _StaySearchSheetState extends State<_StaySearchSheet> {
  late DateTime _checkIn;
  late DateTime _checkOut;
  late int _adults;
  late int _children;
  late int _rooms;

  @override
  void initState() {
    super.initState();
    _checkIn =
        DateTime.tryParse(widget.initial.checkIn) ??
        Dates.today().add(const Duration(days: 7));
    _checkOut =
        DateTime.tryParse(widget.initial.checkOut) ??
        _checkIn.add(const Duration(days: 2));
    _adults = widget.initial.adults.clamp(1, 20);
    _children = widget.initial.children.clamp(0, 20);
    final maxRooms = widget.hotel?.maxRoomsPerBooking ?? 3;
    _rooms = widget.initial.rooms.clamp(1, maxRooms < 3 ? maxRooms : 3);
  }

  Future<void> _pickDates() async {
    final now = Dates.today();
    final first = now;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: first,
      lastDate: now.add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: _checkIn, end: _checkOut),
      helpText: 'Select your stay dates',
      saveText: 'Use these dates',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          datePickerTheme: DatePickerThemeData(
            backgroundColor: context.colors.surface,
            rangeSelectionBackgroundColor: context.colors.primary.withValues(
              alpha: 0.12,
            ),
            rangePickerBackgroundColor: context.colors.surface,
            headerBackgroundColor: AppColors.forest,
            headerForegroundColor: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      _checkIn = picked.start;
      _checkOut = picked.end;
    });
  }

  @override
  Widget build(BuildContext context) {
    final nights = _checkOut.difference(_checkIn).inDays;
    return Padding(
      padding: EdgeInsets.only(
        left: 22,
        right: 22,
        top: 6,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 22,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Plan your stay', style: context.text.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'Live availability · clear prices · free cancellation window',
              style: context.text.bodySmall,
            ),
            const SizedBox(height: 20),
            InkWell(
              onTap: _pickDates,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: context.colors.outline),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _DateCell(
                        label: 'CHECK-IN',
                        value: Dates.display(Dates.apiDate(_checkIn)),
                        sub: widget.hotel?.checkInTime ?? '15:00',
                      ),
                    ),
                    Container(
                      height: 42,
                      width: 1,
                      color: context.colors.outline,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: _DateCell(
                          label: 'CHECK-OUT',
                          value: Dates.display(Dates.apiDate(_checkOut)),
                          sub: widget.hotel?.checkOutTime ?? '11:00',
                          prefix: 'by',
                        ),
                      ),
                    ),
                    const Icon(Icons.edit_calendar_outlined, size: 20),
                  ],
                ),
              ),
            ),
            if (nights > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8, left: 2),
                child: Text(
                  Dates.nightsLabel(nights),
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            const SizedBox(height: 20),
            _CounterRow(
              label: 'Adults',
              hint: 'Ages 13+',
              value: _adults,
              min: 1,
              max: 20,
              onChanged: (value) => setState(() => _adults = value),
            ),
            Divider(color: context.colors.outline),
            _CounterRow(
              label: 'Children',
              hint: 'Ages 0–12',
              value: _children,
              min: 0,
              max: 20,
              onChanged: (value) => setState(() => _children = value),
            ),
            Divider(color: context.colors.outline),
            _CounterRow(
              label: 'Rooms',
              hint: 'Up to 3 for online booking',
              value: _rooms,
              min: 1,
              max: 3,
              onChanged: (value) => setState(() => _rooms = value),
            ),
            const SizedBox(height: 22),
            LoadingButton(
              label: 'Check availability',
              icon: Icons.search_rounded,
              onPressed: () {
                if (!_checkOut.isAfter(_checkIn)) return;
                Navigator.of(context).pop(
                  StayQuery(
                    checkIn: Dates.apiDate(_checkIn),
                    checkOut: Dates.apiDate(_checkOut),
                    adults: _adults,
                    children: _children,
                    rooms: _rooms,
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateCell extends StatelessWidget {
  const _DateCell({
    required this.label,
    required this.value,
    this.sub,
    this.prefix = 'from',
  });

  final String label;
  final String value;
  final String? sub;
  final String prefix;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.text.labelSmall?.copyWith(letterSpacing: 1.5),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.text.titleSmall,
        ),
        if (sub != null) ...[
          const SizedBox(height: 2),
          Text('$prefix $sub', style: context.text.bodySmall),
        ],
      ],
    );
  }
}

class _CounterRow extends StatelessWidget {
  const _CounterRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.hint,
  });

  final String label;
  final String? hint;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: context.text.titleSmall),
                if (hint != null) Text(hint!, style: context.text.bodySmall),
              ],
            ),
          ),
          _StepButton(
            icon: Icons.remove_rounded,
            enabled: value > min,
            onTap: () => onChanged(value - 1),
          ),
          SizedBox(
            width: 44,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: context.text.titleMedium,
            ),
          ),
          _StepButton(
            icon: Icons.add_rounded,
            enabled: value < max,
            onTap: () => onChanged(value + 1),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkResponse(
        onTap: enabled ? onTap : null,
        radius: 24,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: enabled
                  ? context.colors.outline
                  : context.colors.outline.withValues(alpha: 0.4),
            ),
          ),
          child: Icon(
            icon,
            size: 19,
            color: enabled
                ? context.colors.onSurface
                : context.colors.onSurfaceVariant.withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }
}
