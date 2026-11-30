import '../core/config/content.dart';
import 'catalog.dart';

int _int(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

String _string(dynamic value, [String fallback = '']) =>
    value?.toString() ?? fallback;

class StayQuery {
  const StayQuery({
    required this.checkIn,
    required this.checkOut,
    this.adults = 2,
    this.children = 0,
    this.rooms = 1,
  });

  final String checkIn;
  final String checkOut;
  final int adults;
  final int children;
  final int rooms;

  StayQuery copyWith({
    String? checkIn,
    String? checkOut,
    int? adults,
    int? children,
    int? rooms,
  }) => StayQuery(
    checkIn: checkIn ?? this.checkIn,
    checkOut: checkOut ?? this.checkOut,
    adults: adults ?? this.adults,
    children: children ?? this.children,
    rooms: rooms ?? this.rooms,
  );

  Map<String, dynamic> get query => {
    'checkIn': checkIn,
    'checkOut': checkOut,
    'adults': adults,
    'children': children,
  };

  @override
  bool operator ==(Object other) =>
      other is StayQuery &&
      other.checkIn == checkIn &&
      other.checkOut == checkOut &&
      other.adults == adults &&
      other.children == children &&
      other.rooms == rooms;

  @override
  int get hashCode => Object.hash(checkIn, checkOut, adults, children, rooms);
}

class QuoteLine {
  const QuoteLine({
    required this.roomId,
    required this.roomNumber,
    required this.floor,
    required this.roomTypeId,
    required this.roomTypeName,
    required this.roomTypeSlug,
    required this.perNight,
    required this.nightlyRate,
    required this.nights,
    required this.roomTotal,
  });

  final String roomId;
  final String roomNumber;
  final int? floor;
  final String roomTypeId;
  final String roomTypeName;
  final String roomTypeSlug;
  final List<String> perNight;
  final String nightlyRate;
  final int nights;
  final String roomTotal;

  factory QuoteLine.fromJson(Map<String, dynamic> json) => QuoteLine(
    roomId: _string(json['roomId']),
    roomNumber: _string(json['roomNumber']),
    floor: json['floor'] == null ? null : _int(json['floor']),
    roomTypeId: _string(json['roomTypeId']),
    roomTypeName: _string(json['roomTypeName']),
    roomTypeSlug: _string(json['roomTypeSlug']),
    perNight: (json['perNight'] as List<dynamic>? ?? const [])
        .map((item) => item.toString())
        .toList(),
    nightlyRate: _string(json['nightlyRate'], '0'),
    nights: _int(json['nights'], 1),
    roomTotal: _string(json['roomTotal'], '0'),
  );
}

class QuotePromotion {
  const QuotePromotion({
    required this.code,
    required this.type,
    required this.value,
    required this.discount,
  });

  final String code;
  final String type;
  final String value;
  final String discount;

  factory QuotePromotion.fromJson(Map<String, dynamic> json) => QuotePromotion(
    code: _string(json['code']),
    type: _string(json['type']),
    value: _string(json['value']),
    discount: _string(json['discount']),
  );
}

class QuoteBreakdown {
  const QuoteBreakdown({
    required this.subtotal,
    required this.taxes,
    required this.fees,
    required this.discount,
    required this.total,
  });

  final String subtotal;
  final String taxes;
  final String fees;
  final String discount;
  final String total;

  factory QuoteBreakdown.fromJson(Map<String, dynamic> json) => QuoteBreakdown(
    subtotal: _string(json['subtotal'], '0'),
    taxes: _string(json['taxes'], '0'),
    fees: _string(json['fees'], '0'),
    discount: _string(json['discount'], '0'),
    total: _string(json['total'], '0'),
  );
}

class QuoteResult {
  const QuoteResult({
    required this.checkIn,
    required this.checkOut,
    required this.nights,
    required this.adults,
    required this.children,
    required this.currency,
    required this.hotelName,
    required this.checkInTime,
    required this.checkOutTime,
    required this.lines,
    required this.promotion,
    required this.breakdown,
    required this.cancellationWindowHours,
  });

  final String checkIn;
  final String checkOut;
  final int nights;
  final int adults;
  final int children;
  final String currency;
  final String hotelName;
  final String checkInTime;
  final String checkOutTime;
  final List<QuoteLine> lines;
  final QuotePromotion? promotion;
  final QuoteBreakdown breakdown;
  final int cancellationWindowHours;

  factory QuoteResult.fromJson(Map<String, dynamic> json) {
    final hotel = json['hotel'] as Map<String, dynamic>? ?? const {};
    final policy = json['policy'] as Map<String, dynamic>? ?? const {};
    return QuoteResult(
      checkIn: _string(json['checkIn']),
      checkOut: _string(json['checkOut']),
      nights: _int(json['nights'], 1),
      adults: _int(json['adults'], 2),
      children: _int(json['children']),
      currency: _string(json['currency'], AppContent.currencyCode),
      hotelName: _string(hotel['name'], AppContent.brandName),
      checkInTime: _string(hotel['checkInTime'], AppContent.checkInTime),
      checkOutTime: _string(hotel['checkOutTime'], AppContent.checkOutTime),
      lines: (json['lines'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(QuoteLine.fromJson)
          .toList(),
      promotion: json['promotion'] is Map<String, dynamic>
          ? QuotePromotion.fromJson(json['promotion'] as Map<String, dynamic>)
          : null,
      breakdown: QuoteBreakdown.fromJson(
        json['breakdown'] as Map<String, dynamic>? ?? const {},
      ),
      cancellationWindowHours: _int(policy['cancellationWindowHours'], 48),
    );
  }
}

class BookingCreated {
  const BookingCreated({
    required this.id,
    required this.bookingReference,
    required this.bookingStatus,
  });

  final String id;
  final String bookingReference;
  final String bookingStatus;

  factory BookingCreated.fromJson(Map<String, dynamic> json) => BookingCreated(
    id: _string(json['id']),
    bookingReference: _string(json['bookingReference']),
    bookingStatus: _string(json['bookingStatus'], 'PENDING'),
  );
}

class BookingRoomLine {
  const BookingRoomLine({
    required this.roomId,
    required this.roomNumber,
    required this.roomTypeName,
    required this.nightlyRate,
    required this.nights,
    required this.roomTotal,
  });

  final String roomId;
  final String roomNumber;
  final String roomTypeName;
  final String nightlyRate;
  final int nights;
  final String roomTotal;

  factory BookingRoomLine.fromJson(Map<String, dynamic> json) =>
      BookingRoomLine(
        roomId: _string(json['roomId']),
        roomNumber: _string(json['roomNumber']),
        roomTypeName: _string(json['roomTypeName']),
        nightlyRate: _string(json['nightlyRate'], '0'),
        nights: _int(json['nights'], 1),
        roomTotal: _string(json['roomTotal'], '0'),
      );
}

class GuestInfo {
  const GuestInfo({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.email,
    this.phone,
    this.idType,
    this.idNumber,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String? email;
  final String? phone;
  final String? idType;
  final String? idNumber;

  String get fullName => '$firstName $lastName'.trim();

  factory GuestInfo.fromJson(Map<String, dynamic> json) => GuestInfo(
    id: _string(json['id']),
    firstName: _string(json['firstName']),
    lastName: _string(json['lastName']),
    email: json['email'] as String?,
    phone: json['phone'] as String?,
    idType: json['idType'] as String?,
    idNumber: json['idNumber'] as String?,
  );
}

class CancellationInfo {
  const CancellationInfo({
    this.deadline,
    required this.guestAllowed,
    required this.staffAllowed,
    this.reason,
  });

  final String? deadline;
  final bool guestAllowed;
  final bool staffAllowed;
  final String? reason;

  factory CancellationInfo.fromJson(Map<String, dynamic> json) =>
      CancellationInfo(
        deadline: json['deadline'] as String?,
        guestAllowed: json['guestAllowed'] as bool? ?? false,
        staffAllowed: json['staffAllowed'] as bool? ?? false,
        reason: json['reason'] as String?,
      );
}

class PaymentRecord {
  const PaymentRecord({
    required this.id,
    required this.provider,
    this.providerReference,
    required this.amount,
    required this.currency,
    required this.status,
    required this.refundedAmount,
    this.paidAt,
    this.refundedAt,
    required this.createdAt,
  });

  final String id;
  final String provider;
  final String? providerReference;
  final String amount;
  final String currency;
  final String status;
  final String refundedAmount;
  final String? paidAt;
  final String? refundedAt;
  final String createdAt;

  factory PaymentRecord.fromJson(Map<String, dynamic> json) => PaymentRecord(
    id: _string(json['id']),
    provider: _string(json['provider']),
    providerReference: json['providerReference'] as String?,
    amount: _string(json['amount'], '0'),
    currency: _string(json['currency'], 'NGN'),
    status: _string(json['status'], 'PENDING'),
    refundedAmount: _string(json['refundedAmount'], '0'),
    paidAt: json['paidAt'] as String?,
    refundedAt: json['refundedAt'] as String?,
    createdAt: _string(json['createdAt']),
  );
}

class ActivityEntry {
  const ActivityEntry({
    required this.id,
    required this.action,
    required this.createdAt,
    this.userId,
  });

  final String id;
  final String action;
  final String createdAt;
  final String? userId;

  factory ActivityEntry.fromJson(Map<String, dynamic> json) => ActivityEntry(
    id: _string(json['id']),
    action: _string(json['action']),
    createdAt: _string(json['createdAt']),
    userId: json['userId'] as String?,
  );
}

class BookingDetail {
  const BookingDetail({
    required this.id,
    required this.bookingReference,
    required this.hotelId,
    required this.guestId,
    required this.guestName,
    required this.checkIn,
    required this.checkOut,
    required this.nights,
    required this.adults,
    required this.children,
    required this.bookingStatus,
    required this.paymentStatus,
    required this.currency,
    required this.breakdown,
    this.promotionCode,
    this.notes,
    required this.createdAt,
    required this.rooms,
    required this.guest,
    required this.allowedTransitions,
    required this.cancellation,
    required this.payments,
    required this.activity,
    this.createdByName,
    this.roomImage,
    this.hotel,
  });

  final String id;
  final String bookingReference;
  final String hotelId;
  final String guestId;
  final String guestName;
  final String checkIn;
  final String checkOut;
  final int nights;
  final int adults;
  final int children;
  final String bookingStatus;
  final String paymentStatus;
  final String currency;
  final QuoteBreakdown breakdown;
  final String? promotionCode;
  final String? notes;
  final String createdAt;
  final List<BookingRoomLine> rooms;
  final GuestInfo guest;
  final List<String> allowedTransitions;
  final CancellationInfo cancellation;
  final List<PaymentRecord> payments;
  final List<ActivityEntry> activity;
  final String? createdByName;
  final String? roomImage;
  final Hotel? hotel;

  bool get isCancelled => bookingStatus == 'CANCELLED';
  bool get isPaid => paymentStatus == 'PAID';
  bool get isPayable => !isPaid && !isCancelled;

  String get roomSummary =>
      rooms.map((room) => room.roomTypeName).toSet().join(' + ');

  factory BookingDetail.fromJson(
    Map<String, dynamic> json, {
    String? roomImage,
    Hotel? hotel,
  }) => BookingDetail(
    id: _string(json['id']),
    bookingReference: _string(json['bookingReference']),
    hotelId: _string(json['hotelId']),
    guestId: _string(json['guestId']),
    guestName: _string(json['guestName']),
    checkIn: _string(json['checkIn']),
    checkOut: _string(json['checkOut']),
    nights: _int(json['nights'], 1),
    adults: _int(json['adults'], 1),
    children: _int(json['children']),
    bookingStatus: _string(json['bookingStatus'], 'PENDING'),
    paymentStatus: _string(json['paymentStatus'], 'PENDING'),
    currency: _string(json['currency'], 'NGN'),
    breakdown: QuoteBreakdown.fromJson(
      json['breakdown'] as Map<String, dynamic>? ?? const {},
    ),
    promotionCode: json['promotionCode'] as String?,
    notes: json['notes'] as String?,
    createdAt: _string(json['createdAt']),
    rooms: (json['rooms'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(BookingRoomLine.fromJson)
        .toList(),
    guest: GuestInfo.fromJson(
      json['guest'] as Map<String, dynamic>? ?? const {},
    ),
    allowedTransitions:
        (json['allowedTransitions'] as List<dynamic>? ?? const [])
            .map((item) => item.toString())
            .toList(),
    cancellation: CancellationInfo.fromJson(
      json['cancellation'] as Map<String, dynamic>? ?? const {},
    ),
    payments: (json['payments'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(PaymentRecord.fromJson)
        .toList(),
    activity: (json['activity'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ActivityEntry.fromJson)
        .toList(),
    createdByName: json['createdByName'] as String?,
    roomImage: roomImage,
    hotel: hotel,
  );
}

class BookingEnvelope {
  const BookingEnvelope({required this.booking});

  final BookingDetail booking;

  factory BookingEnvelope.fromJson(Map<String, dynamic> json) {
    final hotelJson = json['hotel'];
    return BookingEnvelope(
      booking: BookingDetail.fromJson(
        json['booking'] as Map<String, dynamic>? ?? const {},
        roomImage: json['roomImage'] as String?,
        hotel: hotelJson is Map<String, dynamic>
            ? Hotel.fromJson(hotelJson)
            : null,
      ),
    );
  }
}

class BookingSummaryLite {
  const BookingSummaryLite({
    required this.id,
    required this.bookingReference,
    required this.checkIn,
    required this.checkOut,
    required this.total,
    required this.bookingStatus,
    required this.paymentStatus,
  });

  final String id;
  final String bookingReference;
  final String checkIn;
  final String checkOut;
  final String total;
  final String bookingStatus;
  final String paymentStatus;

  factory BookingSummaryLite.fromJson(Map<String, dynamic> json) =>
      BookingSummaryLite(
        id: _string(json['id']),
        bookingReference: _string(json['bookingReference']),
        checkIn: _string(json['checkIn']).split('T').first,
        checkOut: _string(json['checkOut']).split('T').first,
        total: _string(json['total'], '0'),
        bookingStatus: _string(json['bookingStatus'], 'PENDING'),
        paymentStatus: _string(json['paymentStatus'], 'PENDING'),
      );
}

class InitiatedPayment {
  const InitiatedPayment({
    required this.bookingId,
    required this.checkoutPath,
    required this.created,
  });

  final String? bookingId;
  final String checkoutPath;
  final bool created;

  factory InitiatedPayment.fromJson(Map<String, dynamic> json) {
    final payment = json['payment'] as Map<String, dynamic>?;
    return InitiatedPayment(
      bookingId: payment?['bookingId']?.toString(),
      checkoutPath: _string(json['checkoutPath']),
      created: json['created'] as bool? ?? false,
    );
  }
}
