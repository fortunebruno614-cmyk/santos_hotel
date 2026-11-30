import '../core/network/api_client.dart';
import '../models/booking.dart';

class BookingRepository {
  BookingRepository(this._api);

  final ApiClient _api;

  Future<BookingCreated> createBooking({
    required String hotelId,
    required StayQuery stay,
    required List<String> roomIds,
    required String firstName,
    required String lastName,
    required String email,
    String? phone,
    String? idType,
    String? idNumber,
    String? notes,
    String? promotionCode,
    required String expectedTotal,
  }) async {
    final json = await _api.post<Map<String, dynamic>>(
      '/api/public/checkout',
      body: {
        'hotelId': hotelId,
        'checkIn': stay.checkIn,
        'checkOut': stay.checkOut,
        'adults': stay.adults,
        'children': stay.children,
        'roomIds': roomIds,
        'guest': {
          'firstName': firstName.trim(),
          'lastName': lastName.trim(),
          'email': email.trim().toLowerCase(),
          'phone': _blankToNull(phone),
          'idType': _blankToNull(idType),
          'idNumber': _blankToNull(idNumber),
        },
        'promotionCode': _blankToNull(promotionCode),
        'notes': _blankToNull(notes),
        'expectedTotal': expectedTotal,
      },
    );
    return BookingCreated.fromJson(
      json['booking'] as Map<String, dynamic>? ?? const {},
    );
  }

  Future<BookingEnvelope> reservation(String reference) async {
    final json = await _api.get<Map<String, dynamic>>(
      '/api/mobile/bookings/${Uri.encodeComponent(reference)}',
    );
    return BookingEnvelope.fromJson(json);
  }

  Future<List<BookingSummaryLite>> myBookings() async {
    final json = await _api.get<List<dynamic>>('/api/account/bookings');
    return json
        .whereType<Map<String, dynamic>>()
        .map(BookingSummaryLite.fromJson)
        .toList();
  }

  Future<void> cancel({
    required String bookingId,
    required String reference,
    required bool signedIn,
  }) async {
    if (signedIn) {
      await _api.post<Map<String, dynamic>>(
        '/api/account/bookings/${Uri.encodeComponent(bookingId)}/cancel',
        body: const <String, dynamic>{},
      );
      return;
    }
    await _api.post<Map<String, dynamic>>(
      '/api/public/bookings/${Uri.encodeComponent(reference)}/cancel',
      body: const <String, dynamic>{},
    );
  }

  Future<InitiatedPayment> initiatePayment(String bookingId) async {
    final json = await _api.post<Map<String, dynamic>>(
      '/api/public/payments/initiate',
      body: {'bookingId': bookingId},
    );
    return InitiatedPayment.fromJson(json);
  }

  Future<void> completeMockPayment({
    required String bookingId,
    required String outcome,
  }) async {
    await _api.post<Map<String, dynamic>>(
      '/api/public/payments/mock/complete',
      body: {'bookingId': bookingId, 'outcome': outcome},
    );
  }

  static String? _blankToNull(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }
}
