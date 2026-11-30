import '../core/network/api_client.dart';
import '../models/booking.dart';
import '../models/staff.dart';

class StaffRepository {
  StaffRepository(this._api);

  final ApiClient _api;

  Future<StaffOverview> overview() async {
    final json = await _api.get<Map<String, dynamic>>(
      '/api/mobile/staff/overview',
    );
    return StaffOverview.fromJson(json);
  }

  Future<List<StaffRoom>> rooms() async {
    final json = await _api.get<Map<String, dynamic>>(
      '/api/mobile/staff/rooms',
    );
    return (json['rooms'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(StaffRoom.fromJson)
        .toList();
  }

  Future<StaffRoom> updateRoom(
    String roomId,
    String status, {
    String? note,
  }) async {
    final json = await _api.patch<Map<String, dynamic>>(
      '/api/staff/rooms/${Uri.encodeComponent(roomId)}',
      body: {
        'status': status,
        if (note != null && note.isNotEmpty) 'note': note,
      },
    );
    final room = json['room'] as Map<String, dynamic>? ?? const {};
    return StaffRoom.fromJson({
      ...room,
      'allowedTransitions': json['allowedTransitions'] ?? const [],
    });
  }

  Future<StaffBookingPage> bookings({
    String? query,
    String? status,
    String? paymentStatus,
    int page = 1,
    int pageSize = 25,
  }) async {
    final json = await _api.get<Map<String, dynamic>>(
      '/api/staff/bookings',
      query: {
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        if (status != null && status != 'ALL') 'status': status,
        if (paymentStatus != null && paymentStatus != 'ALL')
          'paymentStatus': paymentStatus,
        'page': page,
        'pageSize': pageSize,
      },
    );
    return StaffBookingPage.fromJson(json);
  }

  Future<BookingDetail> booking(String id) async {
    final json = await _api.get<Map<String, dynamic>>(
      '/api/staff/bookings/${Uri.encodeComponent(id)}',
    );
    return BookingDetail.fromJson(json);
  }

  Future<BookingDetail> transition(
    String bookingId,
    String to, {
    String? note,
  }) async {
    final json = await _api.post<Map<String, dynamic>>(
      '/api/staff/bookings/${Uri.encodeComponent(bookingId)}/transition',
      body: {'to': to, if (note != null && note.isNotEmpty) 'note': note},
    );
    return BookingDetail.fromJson(
      json['booking'] as Map<String, dynamic>? ?? const {},
    );
  }

  Future<StaffPaymentPage> payments({
    String? reference,
    String? status,
    int page = 1,
    int pageSize = 25,
  }) async {
    final json = await _api.get<Map<String, dynamic>>(
      '/api/staff/payments',
      query: {
        if (reference != null && reference.trim().isNotEmpty)
          'reference': reference.trim(),
        if (status != null && status != 'ALL') 'status': status,
        'page': page,
        'pageSize': pageSize,
      },
    );
    return StaffPaymentPage.fromJson(json);
  }

  Future<void> recordDeskPayment(String bookingId) async {
    await _api.post<Map<String, dynamic>>(
      '/api/staff/payments',
      body: {'bookingId': bookingId, 'mode': 'desk'},
    );
  }

  Future<void> refundPayment(String paymentId, {String? amount}) async {
    await _api.post<Map<String, dynamic>>(
      '/api/staff/payments/${Uri.encodeComponent(paymentId)}/refund',
      body: {if (amount != null && amount.isNotEmpty) 'amount': amount},
    );
  }
}
