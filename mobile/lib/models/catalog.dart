import '../core/config/content.dart';

double? _double(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

int _int(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

String _string(dynamic value, [String fallback = '']) =>
    value?.toString() ?? fallback;

class Hotel {
  const Hotel({
    required this.id,
    required this.slug,
    required this.name,
    this.description,
    this.phone,
    this.email,
    this.addressLine1,
    this.addressLine2,
    this.city,
    this.postcode,
    this.country,
    this.latitude,
    this.longitude,
    this.currency = AppContent.currencyCode,
    this.checkInTime = AppContent.checkInTime,
    this.checkOutTime = AppContent.checkOutTime,
    this.cancellationWindowHours = AppContent.cancellationWindowHours,
    this.maxRoomsPerBooking = AppContent.maxRoomsPerBooking,
    this.guestCancellationEnabled = AppContent.guestCancellationEnabled,
    this.taxRatePercent = AppContent.taxRatePercent,
    this.serviceFee = AppContent.serviceFee,
  });

  final String id;
  final String slug;
  final String name;
  final String? description;
  final String? phone;
  final String? email;
  final String? addressLine1;
  final String? addressLine2;
  final String? city;
  final String? postcode;
  final String? country;
  final double? latitude;
  final double? longitude;
  final String currency;
  final String checkInTime;
  final String checkOutTime;
  final int cancellationWindowHours;
  final int maxRoomsPerBooking;
  final bool guestCancellationEnabled;
  final double taxRatePercent;
  final double serviceFee;

  String get address {
    final parts = [
      addressLine1,
      addressLine2,
      city,
      postcode,
      country,
    ].where((part) => part != null && part.trim().isNotEmpty).cast<String>();
    return parts.isEmpty ? AppContent.address : parts.join(', ');
  }

  bool get hasCoordinates => latitude != null && longitude != null;

  factory Hotel.fromJson(Map<String, dynamic> json) => Hotel(
    id: _string(json['id']),
    slug: _string(json['slug']),
    name: _string(json['name'], AppContent.brandName),
    description: json['description'] as String?,
    phone: json['phone'] as String?,
    email: json['email'] as String?,
    addressLine1: json['addressLine1'] as String?,
    addressLine2: json['addressLine2'] as String?,
    city: json['city'] as String?,
    postcode: json['postcode'] as String?,
    country: json['country'] as String?,
    latitude: _double(json['latitude']),
    longitude: _double(json['longitude']),
    currency: _string(json['currency'], AppContent.currencyCode),
    checkInTime: _string(json['checkInTime'], AppContent.checkInTime),
    checkOutTime: _string(json['checkOutTime'], AppContent.checkOutTime),
    cancellationWindowHours: _int(
      json['cancellationWindowHours'],
      AppContent.cancellationWindowHours,
    ),
    maxRoomsPerBooking: _int(
      json['maxRoomsPerBooking'],
      AppContent.maxRoomsPerBooking,
    ),
    guestCancellationEnabled:
        json['guestCancellationEnabled'] as bool? ??
        AppContent.guestCancellationEnabled,
    taxRatePercent:
        _double(json['taxRatePercent']) ?? AppContent.taxRatePercent,
    serviceFee: _double(json['serviceFee']) ?? AppContent.serviceFee,
  );
}

class RoomType {
  const RoomType({
    required this.id,
    required this.slug,
    required this.name,
    required this.description,
    required this.maxAdults,
    required this.maxChildren,
    required this.basePrice,
    required this.images,
    required this.amenities,
    required this.totalRooms,
    required this.isSuite,
    required this.bed,
    this.availableCount,
    this.availableRoomIds = const [],
    this.price,
  });

  final String id;
  final String slug;
  final String name;
  final String description;
  final int maxAdults;
  final int maxChildren;
  final String basePrice;
  final List<String> images;
  final List<String> amenities;
  final int totalRooms;
  final bool isSuite;
  final String bed;
  final int? availableCount;
  final List<String> availableRoomIds;
  final RoomPrice? price;

  String get heroImage =>
      images.isNotEmpty ? images.first : AppContent.roomImageFallback;

  RoomType copyWith({
    int? availableCount,
    List<String>? availableRoomIds,
    RoomPrice? price,
  }) => RoomType(
    id: id,
    slug: slug,
    name: name,
    description: description,
    maxAdults: maxAdults,
    maxChildren: maxChildren,
    basePrice: basePrice,
    images: images,
    amenities: amenities,
    totalRooms: totalRooms,
    isSuite: isSuite,
    bed: bed,
    availableCount: availableCount ?? this.availableCount,
    availableRoomIds: availableRoomIds ?? this.availableRoomIds,
    price: price ?? this.price,
  );

  factory RoomType.fromJson(Map<String, dynamic> json) => RoomType(
    id: _string(json['id']),
    slug: _string(json['slug']),
    name: _string(json['name']),
    description: _string(json['description']),
    maxAdults: _int(json['maxAdults'], 2),
    maxChildren: _int(json['maxChildren']),
    basePrice: _string(json['basePrice'], '0'),
    images: (json['images'] as List<dynamic>? ?? const [])
        .map((item) => item.toString())
        .toList(),
    amenities: (json['amenities'] as List<dynamic>? ?? const [])
        .map((item) => item.toString())
        .toList(),
    totalRooms: _int(json['totalRooms']),
    isSuite: json['isSuite'] as bool? ?? false,
    bed: _string(json['bed'], 'Flexible bedding'),
    availableCount: json['availableCount'] == null
        ? null
        : _int(json['availableCount']),
    availableRoomIds: (json['availableRoomIds'] as List<dynamic>? ?? const [])
        .map((item) => item.toString())
        .toList(),
    price: json['price'] is Map<String, dynamic>
        ? RoomPrice.fromJson(json['price'] as Map<String, dynamic>)
        : null,
  );
}

class RoomPrice {
  const RoomPrice({
    required this.perNight,
    required this.nightlyRate,
    required this.stayTotal,
    required this.currency,
  });

  final List<String> perNight;
  final String nightlyRate;
  final String stayTotal;
  final String currency;

  factory RoomPrice.fromJson(Map<String, dynamic> json) => RoomPrice(
    perNight: (json['perNight'] as List<dynamic>? ?? const [])
        .map((item) => item.toString())
        .toList(),
    nightlyRate: _string(json['nightlyRate'], '0'),
    stayTotal: _string(json['stayTotal'], '0'),
    currency: _string(json['currency'], 'NGN'),
  );
}

class InventoryRoom {
  const InventoryRoom({
    required this.id,
    required this.roomNumber,
    required this.floor,
    required this.typeSlug,
    required this.typeName,
    required this.basePrice,
    required this.isSuite,
  });

  final String id;
  final String roomNumber;
  final int? floor;
  final String typeSlug;
  final String typeName;
  final String basePrice;
  final bool isSuite;

  factory InventoryRoom.fromJson(Map<String, dynamic> json) => InventoryRoom(
    id: _string(json['id']),
    roomNumber: _string(json['roomNumber']),
    floor: json['floor'] == null ? null : _int(json['floor']),
    typeSlug: _string(json['typeSlug']),
    typeName: _string(json['typeName']),
    basePrice: _string(json['basePrice'], '0'),
    isSuite: json['isSuite'] as bool? ?? false,
  );
}

class ContentRecord {
  const ContentRecord({
    required this.key,
    required this.title,
    required this.body,
  });

  final String key;
  final String title;
  final String body;

  factory ContentRecord.fromJson(Map<String, dynamic> json) => ContentRecord(
    key: _string(json['key']),
    title: _string(json['title']),
    body: _string(json['body']),
  );
}

class CatalogData {
  const CatalogData({
    required this.hotel,
    required this.rooms,
    required this.inventory,
    required this.content,
    required this.gallery,
  });

  final Hotel hotel;
  final List<RoomType> rooms;
  final List<InventoryRoom> inventory;
  final Map<String, ContentRecord> content;
  final List<String> gallery;

  ContentRecord? contentFor(String key) => content[key];

  factory CatalogData.fromJson(Map<String, dynamic> json) {
    final contentJson = json['content'] as Map<String, dynamic>? ?? const {};
    final content = <String, ContentRecord>{};
    for (final entry in contentJson.entries) {
      if (entry.value is Map<String, dynamic>) {
        content[entry.key] = ContentRecord.fromJson(
          entry.value as Map<String, dynamic>,
        );
      }
    }
    return CatalogData(
      hotel: Hotel.fromJson(json['hotel'] as Map<String, dynamic>? ?? const {}),
      rooms: (json['rooms'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(RoomType.fromJson)
          .toList(),
      inventory: (json['inventory'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(InventoryRoom.fromJson)
          .toList(),
      content: content,
      gallery: (json['gallery'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
    );
  }
}

class RoomDetailData {
  const RoomDetailData({
    required this.hotel,
    required this.room,
    required this.inventory,
  });

  final Hotel hotel;
  final RoomType room;
  final List<InventoryRoom> inventory;

  factory RoomDetailData.fromJson(Map<String, dynamic> json) => RoomDetailData(
    hotel: Hotel.fromJson(json['hotel'] as Map<String, dynamic>? ?? const {}),
    room: RoomType.fromJson(json['room'] as Map<String, dynamic>? ?? const {}),
    inventory: (json['inventory'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(InventoryRoom.fromJson)
        .toList(),
  );
}

class AvailabilityListing {
  const AvailabilityListing({
    required this.rooms,
    required this.currency,
    this.error,
    required this.mode,
  });

  final List<RoomType> rooms;
  final String currency;
  final String? error;
  final String mode;

  factory AvailabilityListing.fromJson(Map<String, dynamic> json) =>
      AvailabilityListing(
        rooms: (json['rooms'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(RoomType.fromJson)
            .toList(),
        currency: _string(json['currency'], 'NGN'),
        error: json['error'] as String?,
        mode: _string(json['mode'], 'listing'),
      );
}

class AvailableRoom {
  const AvailableRoom({
    required this.id,
    required this.roomNumber,
    required this.floor,
    required this.status,
  });

  final String id;
  final String roomNumber;
  final int? floor;
  final String status;

  factory AvailableRoom.fromJson(Map<String, dynamic> json) => AvailableRoom(
    id: _string(json['id']),
    roomNumber: _string(json['roomNumber']),
    floor: json['floor'] == null ? null : _int(json['floor']),
    status: _string(json['status'], 'AVAILABLE'),
  );
}

class AvailabilityType {
  const AvailabilityType({
    required this.id,
    required this.name,
    required this.slug,
    required this.maxAdults,
    required this.maxChildren,
    required this.basePrice,
    required this.totalRooms,
    required this.availableRooms,
    required this.availableCount,
  });

  final String id;
  final String name;
  final String slug;
  final int maxAdults;
  final int maxChildren;
  final String basePrice;
  final int totalRooms;
  final List<AvailableRoom> availableRooms;
  final int availableCount;

  factory AvailabilityType.fromJson(Map<String, dynamic> json) =>
      AvailabilityType(
        id: _string(json['id']),
        name: _string(json['name']),
        slug: _string(json['slug']),
        maxAdults: _int(json['maxAdults'], 2),
        maxChildren: _int(json['maxChildren']),
        basePrice: _string(json['basePrice'], '0'),
        totalRooms: _int(json['totalRooms']),
        availableRooms: (json['availableRooms'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(AvailableRoom.fromJson)
            .toList(),
        availableCount: _int(json['availableCount']),
      );
}

class AvailabilityResult {
  const AvailabilityResult({
    required this.checkIn,
    required this.checkOut,
    required this.adults,
    required this.children,
    required this.nights,
    required this.roomTypes,
    required this.availableRoomCount,
    required this.hasAvailability,
  });

  final String checkIn;
  final String checkOut;
  final int adults;
  final int children;
  final int nights;
  final List<AvailabilityType> roomTypes;
  final int availableRoomCount;
  final bool hasAvailability;

  AvailabilityType? typeFor(String id) {
    for (final type in roomTypes) {
      if (type.id == id) return type;
    }
    return null;
  }

  factory AvailabilityResult.fromJson(Map<String, dynamic> json) =>
      AvailabilityResult(
        checkIn: _string(json['checkIn']).split('T').first,
        checkOut: _string(json['checkOut']).split('T').first,
        adults: _int(json['adults'], 2),
        children: _int(json['children']),
        nights: _int(json['nights'], 1),
        roomTypes: (json['roomTypes'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(AvailabilityType.fromJson)
            .toList(),
        availableRoomCount: _int(json['availableRoomCount']),
        hasAvailability: json['hasAvailability'] as bool? ?? false,
      );
}
