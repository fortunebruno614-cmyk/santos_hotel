/// Single source of truth for the app's fixed, human-facing details.
///
/// Live business data still comes from the backend catalog: hotel name,
/// address, phone, e-mail, check-in/out times, cancellation window and
/// photographs are preferred from the API. This file holds the branded copy,
/// contact links, policy defaults and media fallbacks used before the API
/// answers — or when a field has not been configured yet — so each screen does
/// not hard-code its own version of "Santo Hotel".
///
/// Edit copy, links and defaults here. Values marked TODO must be confirmed by
/// the hotel before a store release.
class AppContent {
  const AppContent._();

  // ---------------------------------------------------------------------------
  // Identity
  // ---------------------------------------------------------------------------

  static const String brandName = 'Santo Hotel';
  static const String legalName = 'Santo Hotel Ltd';
  static const String tagline = 'A considered stay. A genuine welcome.';

  static const String heroEyebrow = 'A WARM WELCOME TO SANTO';
  static const String heroTitleFallback = 'Your stay, thoughtfully designed.';
  static const String heroBodyFallback =
      'Discover comfort, exceptional hospitality, and a stay tailored to you at Santo Hotel.';

  static const String aboutHeadline =
      'A considered stay in the heart of Lagos.';
  static const String aboutBody =
      'Santo Hotel is a quiet, considered retreat shaped by natural materials, warm service and an easy sense of calm. Every space is designed to help you slow down and feel at home.';

  static const String footerNote = 'A considered stay, in the heart of Lagos.';

  static String copyrightNotice() =>
      '© ${DateTime.now().year} $brandName. All rights reserved.';

  // ---------------------------------------------------------------------------
  // Contact
  // ---------------------------------------------------------------------------

  /// Reservations inbox. Leave empty until the hotel confirms it — the live
  /// catalog value wins when configured, and the contact screen explains that
  /// e-mail is pending rather than sending to an invented address.
  static const String email = '';

  /// TODO: add the front-desk number once confirmed.
  static const String phone = '';

  /// TODO: add the WhatsApp number in international format (e.g. +234...).
  static const String whatsapp = '';

  static const String addressLine1 = 'Adetokunbo Ademola Street';
  static const String addressLine2 = 'Victoria Island';
  static const String city = 'Lagos';
  static const String postcode = '500001';
  static const String country = 'Nigeria';

  static const String address =
      '$addressLine1, $addressLine2, $city, $postcode, $country';

  static const String addressShort = '$addressLine2, $city';

  static const double latitude = 6.426588;
  static const double longitude = 3.429399;

  static const String mapsQuery =
      '$brandName, $addressLine1, $addressLine2, $city';

  static String get directionsUrl =>
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(mapsQuery)}';

  static String get coordinatesQuery => '$latitude,$longitude';

  static bool get hasPhone => phone.trim().isNotEmpty;
  static bool get hasWhatsapp => whatsapp.trim().isNotEmpty;

  static String mailto({String subject = '$brandName enquiry', String? body}) {
    final query = <String, String>{'subject': subject};
    if (body != null && body.isNotEmpty) query['body'] = body;
    return Uri(
      scheme: 'mailto',
      path: email,
      queryParameters: query,
    ).toString();
  }

  // ---------------------------------------------------------------------------
  // Stay defaults (the backend overrides these when it has values)
  // ---------------------------------------------------------------------------

  static const String currencyCode = 'NGN';
  static const String currencySymbol = '₦';

  static const String checkInTime = '15:00';
  static const String checkOutTime = '11:00';
  static const int cancellationWindowHours = 48;
  static const int maxRoomsPerBooking = 10;
  static const bool guestCancellationEnabled = true;
  static const double taxRatePercent = 0;
  static const double serviceFee = 0;

  static const String checkInSummary = 'Check-in from $checkInTime';
  static const String checkOutSummary = 'Check-out by $checkOutTime';
  static const String cancellationSummary =
      'Free cancellation up to $cancellationWindowHours hours before check-in';

  static const String emailPending = 'Email address being confirmed';
  static const String phonePending = 'Phone number being confirmed';
  static const String paymentReceived =
      'Payment received. We look forward to welcoming you to $brandName.';

  // ---------------------------------------------------------------------------
  // Links
  // ---------------------------------------------------------------------------

  /// TODO: confirm the production domain.
  static const String websiteUrl = 'https://santohotel.com';
  static const String privacyUrl = '$websiteUrl/privacy';
  static const String termsUrl = '$websiteUrl/terms';
  static const String supportEmail = email;

  /// TODO: replace with the real profiles (leave empty to hide them).
  static const String instagramUrl = '';
  static const String facebookUrl = '';
  static const String xUrl = '';
  static const String tiktokUrl = '';

  // ---------------------------------------------------------------------------
  // Media
  // ---------------------------------------------------------------------------

  static const String lobbyImage = '/images/santo-lobby.jpg';
  static const String poolImage = '/images/santo-pool.jpg';
  static const String roomImage = '/images/santo-room.jpg';
  static const String suiteImage = '/images/santo-suite.jpg';
  static const String twinImage = '/images/santo-twin.jpg';

  /// Branded gallery used when the catalog returns no photographs.
  static const List<String> galleryImages = [lobbyImage, poolImage, roomImage];

  static const String roomImageFallback = roomImage;

  /// Bundled asset used when a network image is missing or fails to load.
  static const String assetRoomImage = 'assets/images/santo-room.jpg';
}
