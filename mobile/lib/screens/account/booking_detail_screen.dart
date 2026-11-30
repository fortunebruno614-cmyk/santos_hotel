import 'package:material_ui/material_ui.dart';

import '../booking/confirmation_screen.dart';

/// Account entry point for one reservation. The confirmation view already
/// contains the authoritative detail, payment and cancellation actions.
class BookingDetailScreen extends StatelessWidget {
  const BookingDetailScreen({super.key, required this.reference});

  final String reference;

  @override
  Widget build(BuildContext context) {
    return ConfirmationScreen(reference: reference);
  }
}
