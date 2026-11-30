import '../core/network/api_client.dart';
import '../models/booking.dart';
import '../models/catalog.dart';

class CatalogRepository {
  CatalogRepository(this._api);

  final ApiClient _api;

  Future<CatalogData> catalog() async {
    final json = await _api.get<Map<String, dynamic>>('/api/mobile/catalog');
    return CatalogData.fromJson(json);
  }

  Future<RoomDetailData> room(String slug) async {
    final json = await _api.get<Map<String, dynamic>>(
      '/api/mobile/rooms/$slug',
    );
    return RoomDetailData.fromJson(json);
  }

  Future<AvailabilityResult> availability(StayQuery query) async {
    final json = await _api.get<Map<String, dynamic>>(
      '/api/public/availability',
      query: query.query,
    );
    return AvailabilityResult.fromJson(json);
  }

  Future<AvailabilityListing> listing({StayQuery? query}) async {
    final json = await _api.get<Map<String, dynamic>>(
      '/api/mobile/availability',
      query: query == null ? null : {...query.query, 'rooms': query.rooms},
    );
    return AvailabilityListing.fromJson(json);
  }

  Future<QuoteResult> quote({
    required StayQuery stay,
    required List<String> roomIds,
    String? promotionCode,
  }) async {
    final json = await _api.get<Map<String, dynamic>>(
      '/api/public/quote',
      query: {
        ...stay.query,
        'rooms': roomIds.join(','),
        if (promotionCode != null && promotionCode.trim().isNotEmpty)
          'promotionCode': promotionCode.trim(),
      },
    );
    return QuoteResult.fromJson(json);
  }
}
