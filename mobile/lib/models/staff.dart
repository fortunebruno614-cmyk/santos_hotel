int _int(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

String _string(dynamic value, [String fallback = '']) =>
    value?.toString() ?? fallback;

class DashboardBooking {
  const DashboardBooking({
    required this.id,
    required this.bookingReference,
    required this.guestName,
    required this.roomNumbers,
    required this.adults,
    required this.children,
    required this.total,
    required this.bookingStatus,
    required this.paymentStatus,
    required this.checkIn,
    required this.checkOut,
    this.notes,
  });

  final String id;
  final String bookingReference;
  final String guestName;
  final List<String> roomNumbers;
  final int adults;
  final int children;
  final String total;
  final String bookingStatus;
  final String paymentStatus;
  final String checkIn;
  final String checkOut;
  final String? notes;

  factory DashboardBooking.fromJson(Map<String, dynamic> json) =>
      DashboardBooking(
        id: _string(json['id']),
        bookingReference: _string(json['bookingReference']),
        guestName: _string(json['guestName']),
        roomNumbers: (json['roomNumbers'] as List<dynamic>? ?? const [])
            .map((item) => item.toString())
            .toList(),
        adults: _int(json['adults'], 1),
        children: _int(json['children']),
        total: _string(json['total'], '0'),
        bookingStatus: _string(json['bookingStatus'], 'PENDING'),
        paymentStatus: _string(json['paymentStatus'], 'PENDING'),
        checkIn: _string(json['checkIn']),
        checkOut: _string(json['checkOut']),
        notes: json['notes'] as String?,
      );
}

class HousekeepingStats {
  const HousekeepingStats({
    required this.cleaning,
    required this.maintenance,
    required this.outOfService,
    required this.available,
  });

  final int cleaning;
  final int maintenance;
  final int outOfService;
  final int available;

  factory HousekeepingStats.fromJson(Map<String, dynamic> json) =>
      HousekeepingStats(
        cleaning: _int(json['cleaning']),
        maintenance: _int(json['maintenance']),
        outOfService: _int(json['outOfService']),
        available: _int(json['available']),
      );
}

class BoardCell {
  const BoardCell({
    required this.night,
    required this.kind,
    this.bookingReference,
  });

  final String night;
  final String kind;
  final String? bookingReference;

  factory BoardCell.fromJson(Map<String, dynamic> json) => BoardCell(
    night: _string(json['night']),
    kind: _string(json['kind'], 'free'),
    bookingReference: json['bookingReference']?.toString(),
  );
}

class BoardRoom {
  const BoardRoom({
    required this.id,
    required this.roomNumber,
    required this.floor,
    required this.roomTypeName,
    required this.status,
    required this.cells,
  });

  final String id;
  final String roomNumber;
  final int? floor;
  final String roomTypeName;
  final String status;
  final List<BoardCell> cells;

  factory BoardRoom.fromJson(Map<String, dynamic> json) => BoardRoom(
    id: _string(json['id']),
    roomNumber: _string(json['roomNumber']),
    floor: json['floor'] == null ? null : _int(json['floor']),
    roomTypeName: _string(json['roomTypeName']),
    status: _string(json['status'], 'AVAILABLE'),
    cells: (json['cells'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(BoardCell.fromJson)
        .toList(),
  );
}

class StaffOverview {
  const StaffOverview({
    required this.today,
    required this.currency,
    required this.checkInTime,
    required this.checkOutTime,
    required this.arrivals,
    required this.departures,
    required this.inHouse,
    required this.checkedOutToday,
    required this.sold,
    required this.sellable,
    required this.occupancyPercent,
    required this.housekeeping,
    required this.boardNights,
    required this.boardRooms,
  });

  final String today;
  final String currency;
  final String checkInTime;
  final String checkOutTime;
  final List<DashboardBooking> arrivals;
  final List<DashboardBooking> departures;
  final List<DashboardBooking> inHouse;
  final int checkedOutToday;
  final int sold;
  final int sellable;
  final String occupancyPercent;
  final HousekeepingStats housekeeping;
  final List<String> boardNights;
  final List<BoardRoom> boardRooms;

  factory StaffOverview.fromJson(Map<String, dynamic> json) {
    final occupancy = json['occupancy'] as Map<String, dynamic>? ?? const {};
    final board = json['board'] as Map<String, dynamic>? ?? const {};
    List<DashboardBooking> rows(String key) =>
        (json[key] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(DashboardBooking.fromJson)
            .toList();
    return StaffOverview(
      today: _string(json['today']),
      currency: _string(json['currency'], 'NGN'),
      checkInTime: _string(json['checkInTime'], '15:00'),
      checkOutTime: _string(json['checkOutTime'], '11:00'),
      arrivals: rows('arrivals'),
      departures: rows('departures'),
      inHouse: rows('inHouse'),
      checkedOutToday: _int(json['checkedOutToday']),
      sold: _int(occupancy['sold']),
      sellable: _int(occupancy['sellable']),
      occupancyPercent: _string(occupancy['percent'], '0'),
      housekeeping: HousekeepingStats.fromJson(
        json['housekeeping'] as Map<String, dynamic>? ?? const {},
      ),
      boardNights: (board['nights'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
      boardRooms: (board['rooms'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(BoardRoom.fromJson)
          .toList(),
    );
  }
}

class StaffRoom {
  const StaffRoom({
    required this.id,
    required this.roomNumber,
    required this.floor,
    required this.status,
    this.notes,
    required this.roomTypeName,
    required this.roomTypeSlug,
    required this.allowedTransitions,
  });

  final String id;
  final String roomNumber;
  final int? floor;
  final String status;
  final String? notes;
  final String roomTypeName;
  final String roomTypeSlug;
  final List<String> allowedTransitions;

  factory StaffRoom.fromJson(Map<String, dynamic> json) => StaffRoom(
    id: _string(json['id']),
    roomNumber: _string(json['roomNumber']),
    floor: json['floor'] == null ? null : _int(json['floor']),
    status: _string(json['status'], 'AVAILABLE'),
    notes: json['notes'] as String?,
    roomTypeName: _string(json['roomTypeName']),
    roomTypeSlug: _string(json['roomTypeSlug']),
    allowedTransitions:
        (json['allowedTransitions'] as List<dynamic>? ?? const [])
            .map((item) => item.toString())
            .toList(),
  );
}

class StaffBookingRow {
  const StaffBookingRow({
    required this.id,
    required this.bookingReference,
    required this.guestName,
    this.guestEmail,
    required this.checkIn,
    required this.checkOut,
    required this.nights,
    required this.adults,
    required this.children,
    required this.bookingStatus,
    required this.paymentStatus,
    required this.total,
    required this.roomNumbers,
    required this.createdAt,
  });

  final String id;
  final String bookingReference;
  final String guestName;
  final String? guestEmail;
  final String checkIn;
  final String checkOut;
  final int nights;
  final int adults;
  final int children;
  final String bookingStatus;
  final String paymentStatus;
  final String total;
  final List<String> roomNumbers;
  final String createdAt;

  factory StaffBookingRow.fromJson(Map<String, dynamic> json) =>
      StaffBookingRow(
        id: _string(json['id']),
        bookingReference: _string(json['bookingReference']),
        guestName: _string(json['guestName']),
        guestEmail: json['guestEmail'] as String?,
        checkIn: _string(json['checkIn']),
        checkOut: _string(json['checkOut']),
        nights: _int(json['nights'], 1),
        adults: _int(json['adults'], 1),
        children: _int(json['children']),
        bookingStatus: _string(json['bookingStatus'], 'PENDING'),
        paymentStatus: _string(json['paymentStatus'], 'PENDING'),
        total: _string(json['total'], '0'),
        roomNumbers: (json['roomNumbers'] as List<dynamic>? ?? const [])
            .map((item) => item.toString())
            .toList(),
        createdAt: _string(json['createdAt']),
      );
}

class StaffPaymentRow {
  const StaffPaymentRow({
    required this.id,
    required this.bookingId,
    required this.bookingReference,
    required this.bookingStatus,
    required this.paymentStatus,
    required this.guestName,
    required this.provider,
    this.providerReference,
    required this.amount,
    required this.refundedAmount,
    required this.currency,
    required this.status,
    this.paidAt,
    this.refundedAt,
    required this.createdAt,
  });

  final String id;
  final String bookingId;
  final String bookingReference;
  final String bookingStatus;
  final String paymentStatus;
  final String guestName;
  final String provider;
  final String? providerReference;
  final String amount;
  final String refundedAmount;
  final String currency;
  final String status;
  final String? paidAt;
  final String? refundedAt;
  final String createdAt;

  factory StaffPaymentRow.fromJson(Map<String, dynamic> json) =>
      StaffPaymentRow(
        id: _string(json['id']),
        bookingId: _string(json['bookingId']),
        bookingReference: _string(json['bookingReference']),
        bookingStatus: _string(json['bookingStatus'], 'PENDING'),
        paymentStatus: _string(json['paymentStatus'], 'PENDING'),
        guestName: _string(json['guestName']),
        provider: _string(json['provider']),
        providerReference: json['providerReference'] as String?,
        amount: _string(json['amount'], '0'),
        refundedAmount: _string(json['refundedAmount'], '0'),
        currency: _string(json['currency'], 'NGN'),
        status: _string(json['status'], 'PENDING'),
        paidAt: json['paidAt'] as String?,
        refundedAt: json['refundedAt'] as String?,
        createdAt: _string(json['createdAt']),
      );
}

class StaffPaymentPage {
  const StaffPaymentPage({
    required this.rows,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  final List<StaffPaymentRow> rows;
  final int total;
  final int page;
  final int pageSize;

  factory StaffPaymentPage.fromJson(Map<String, dynamic> json) =>
      StaffPaymentPage(
        rows: (json['rows'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(StaffPaymentRow.fromJson)
            .toList(),
        total: _int(json['total']),
        page: _int(json['page'], 1),
        pageSize: _int(json['pageSize'], 25),
      );
}

class StaffBookingPage {
  const StaffBookingPage({
    required this.rows,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  final List<StaffBookingRow> rows;
  final int total;
  final int page;
  final int pageSize;

  factory StaffBookingPage.fromJson(Map<String, dynamic> json) =>
      StaffBookingPage(
        rows: (json['rows'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(StaffBookingRow.fromJson)
            .toList(),
        total: _int(json['total']),
        page: _int(json['page'], 1),
        pageSize: _int(json['pageSize'], 25),
      );
}
