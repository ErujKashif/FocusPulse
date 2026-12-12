import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/place_model.dart';
import '../utils/constants.dart';
import '../utils/haversine.dart';

class PlacesApiException implements Exception {
  const PlacesApiException(this.message, {this.isNetworkError = false});

  final String message;
  final bool isNetworkError;

  @override
  String toString() => message;
}

/// Fetches nearby libraries, study centres, and cafés from Google Places API (New)
/// when `PLACES_API_KEY` is provided via `--dart-define`, with automatic live
/// fallback to OpenStreetMap Overpass API so the app works out-of-the-box.
class PlacesService {
  PlacesService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<PlaceModel>> fetchNearbyPlaces({
    required double latitude,
    required double longitude,
    int radiusMeters = AppConstants.searchRadiusMeters,
  }) async {
    if (AppConstants.placesApiKey.isNotEmpty) {
      try {
        final googlePlaces = await _fetchFromGooglePlacesNew(
          latitude: latitude,
          longitude: longitude,
          radiusMeters: radiusMeters,
        );
        if (googlePlaces.isNotEmpty) {
          return _sortByHaversine(googlePlaces, latitude, longitude);
        }
      } catch (_) {
        // Fall through to Overpass if Google Places key quota/config fails.
      }
    }

    final osmPlaces = await _fetchFromOverpass(
      latitude: latitude,
      longitude: longitude,
      radiusMeters: radiusMeters,
    );
    return _sortByHaversine(osmPlaces, latitude, longitude);
  }

  Future<List<PlaceModel>> _fetchFromGooglePlacesNew({
    required double latitude,
    required double longitude,
    required int radiusMeters,
  }) async {
    final uri = Uri.parse(
      'https://places.googleapis.com/v1/places:searchNearby',
    );
    final body = jsonEncode({
      'includedTypes': ['library', 'university', 'cafe', 'book_store'],
      'maxResultCount': 20,
      'locationRestriction': {
        'circle': {
          'center': {'latitude': latitude, 'longitude': longitude},
          'radius': radiusMeters.toDouble(),
        },
      },
    });

    final response = await _client
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'X-Goog-Api-Key': AppConstants.placesApiKey,
            'X-Goog-FieldMask':
                'places.id,places.displayName,places.formattedAddress,places.location,places.types,places.rating,places.userRatingCount,places.currentOpeningHours',
          },
          body: body,
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw PlacesApiException(
        'Google Places API returned HTTP ${response.statusCode}',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final rawPlaces = (decoded['places'] as List?) ?? [];
    final results = <PlaceModel>[];

    for (final item in rawPlaces) {
      if (item is! Map<String, dynamic>) continue;
      final id = (item['id'] as String?) ?? '';
      final displayName =
          (item['displayName'] as Map?)?['text'] as String? ?? 'Study Spot';
      final address =
          (item['formattedAddress'] as String?) ?? 'Nearby study location';
      final loc = item['location'] as Map<String, dynamic>?;
      final lat = (loc?['latitude'] as num?)?.toDouble();
      final lng = (loc?['longitude'] as num?)?.toDouble();
      if (id.isEmpty || lat == null || lng == null) continue;

      final types = (item['types'] as List?)?.whereType<String>().toList() ?? [];
      final category = _classifyGoogleTypes(types, displayName);
      final openHours = item['currentOpeningHours'] as Map<String, dynamic>?;
      final isOpen = openHours?['openNow'] as bool?;

      results.add(
        PlaceModel(
          id: 'g_$id',
          name: displayName,
          address: address,
          latitude: lat,
          longitude: lng,
          category: category,
          distanceMeters: Haversine.distanceMeters(latitude, longitude, lat, lng),
          isOpen: isOpen,
          rating: (item['rating'] as num?)?.toDouble(),
          userRatingCount: (item['userRatingCount'] as num?)?.toInt(),
          source: 'google_places',
        ),
      );
    }

    return results;
  }

  Future<List<PlaceModel>> _fetchFromOverpass({
    required double latitude,
    required double longitude,
    required int radiusMeters,
  }) async {
    final query = '''
[out:json][timeout:18];
(
  node["amenity"="library"](around:$radiusMeters,$latitude,$longitude);
  way["amenity"="library"](around:$radiusMeters,$latitude,$longitude);
  node["amenity"="cafe"](around:$radiusMeters,$latitude,$longitude);
  way["amenity"="cafe"](around:$radiusMeters,$latitude,$longitude);
  node["amenity"~"college|university|coworking_space|community_centre"](around:$radiusMeters,$latitude,$longitude);
  way["amenity"~"college|university|coworking_space|community_centre"](around:$radiusMeters,$latitude,$longitude);
  node["office"="coworking"](around:$radiusMeters,$latitude,$longitude);
);
out center 40;
''';

    final endpoints = [
      'https://overpass-api.de/api/interpreter',
      'https://overpass.kumi.systems/api/interpreter',
      'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
    ];

    http.Response? successResponse;
    Object? lastError;

    for (final endpoint in endpoints) {
      try {
        final response = await _client
            .post(
              Uri.parse(endpoint),
              headers: {
                'Content-Type': 'application/x-www-form-urlencoded',
                'Accept': 'application/json',
              },
              body: {'data': query},
            )
            .timeout(const Duration(seconds: 20));
        final bodyTrimmed = response.body.trimLeft();
        if (response.statusCode == 200 && bodyTrimmed.startsWith('{')) {
          successResponse = response;
          break;
        }
        lastError = PlacesApiException(
          response.statusCode == 200
              ? 'Places server returned an invalid response. Retrying...'
              : 'Places service returned status ${response.statusCode}.',
        );
      } on SocketException {
        lastError = const PlacesApiException(
          'No internet connection. Connect to Wi-Fi or mobile data to search nearby places.',
          isNetworkError: true,
        );
      } on TimeoutException {
        lastError = const PlacesApiException(
          'Nearby places request timed out. Please try again.',
          isNetworkError: true,
        );
      } catch (e) {
        lastError = PlacesApiException('Failed to load nearby places: $e');
      }
    }

    if (successResponse == null) {
      if (lastError is PlacesApiException) throw lastError;
      throw const PlacesApiException(
        'Could not reach nearby places service. Please try again.',
      );
    }

    final decoded = jsonDecode(successResponse.body) as Map<String, dynamic>;
    final elements = (decoded['elements'] as List?) ?? [];
    final results = <PlaceModel>[];
    final seenNames = <String>{};

    for (final raw in elements) {
      if (raw is! Map<String, dynamic>) continue;
      final tags = (raw['tags'] as Map?)?.cast<String, dynamic>() ?? {};
      final name = (tags['name'] as String?)?.trim();
      if (name == null || name.isEmpty) continue;

      final lat = (raw['lat'] as num?)?.toDouble() ??
          ((raw['center'] as Map?)?['lat'] as num?)?.toDouble();
      final lng = (raw['lon'] as num?)?.toDouble() ??
          ((raw['center'] as Map?)?['lon'] as num?)?.toDouble();
      if (lat == null || lng == null) continue;

      final dedupeKey = '${name.toLowerCase()}_${lat.toStringAsFixed(3)}';
      if (!seenNames.add(dedupeKey)) continue;

      final category = _classifyOsmTags(tags, name);
      final address = _buildOsmAddress(tags);
      final openingHours = tags['opening_hours'] as String?;

      results.add(
        PlaceModel(
          id: 'osm_${raw['type']}_${raw['id']}',
          name: name,
          address: address,
          latitude: lat,
          longitude: lng,
          category: category,
          distanceMeters: Haversine.distanceMeters(latitude, longitude, lat, lng),
          isOpen: openingHours != null ? _inferOpenStatus(openingHours) : null,
          openingHoursText: openingHours,
          source: 'overpass',
        ),
      );
    }

    return results;
  }

  List<PlaceModel> _sortByHaversine(
    List<PlaceModel> places,
    double userLat,
    double userLng,
  ) {
    final withDistances = places
        .map(
          (p) => p.copyWith(
            distanceMeters: Haversine.distanceMeters(
              userLat,
              userLng,
              p.latitude,
              p.longitude,
            ),
          ),
        )
        .toList();
    withDistances.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    return withDistances;
  }

  PlaceCategory _classifyGoogleTypes(List<String> types, String name) {
    final lower = name.toLowerCase();
    if (types.contains('library') || lower.contains('library')) {
      return PlaceCategory.library;
    }
    if (types.contains('cafe') ||
        lower.contains('cafe') ||
        lower.contains('coffee')) {
      return PlaceCategory.cafe;
    }
    return PlaceCategory.studyCentre;
  }

  PlaceCategory _classifyOsmTags(Map<String, dynamic> tags, String name) {
    final amenity = (tags['amenity'] as String? ?? '').toLowerCase();
    final lower = name.toLowerCase();
    if (amenity == 'library' || lower.contains('library')) {
      return PlaceCategory.library;
    }
    if (amenity == 'cafe' ||
        lower.contains('cafe') ||
        lower.contains('café') ||
        lower.contains('coffee')) {
      return PlaceCategory.cafe;
    }
    return PlaceCategory.studyCentre;
  }

  String _buildOsmAddress(Map<String, dynamic> tags) {
    final parts = <String>[
      if (tags['addr:housenumber'] != null && tags['addr:street'] != null)
        '${tags['addr:housenumber']} ${tags['addr:street']}'
      else if (tags['addr:street'] != null)
        '${tags['addr:street']}',
      if (tags['addr:suburb'] != null) '${tags['addr:suburb']}',
      if (tags['addr:city'] != null) '${tags['addr:city']}',
    ];
    if (parts.isEmpty) {
      return (tags['addr:full'] as String?) ?? 'Address available on arrival';
    }
    return parts.join(', ');
  }

  bool? _inferOpenStatus(String hours) {
    final normalized = hours.trim().toLowerCase();
    if (normalized == '24/7') return true;
    return null;
  }
}
