import 'dart:math' as math;

/// Utility class for calculating great-circle distances between coordinates
/// using the Haversine formula.
class Haversine {
  static const double _earthRadiusMeters = 6371000.0;

  /// Returns distance in meters between ([lat1], [lng1]) and ([lat2], [lng2]).
  static double distanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);

    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(lat1)) *
            math.cos(_toRadians(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);

    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusMeters * c;
  }

  /// Formats a distance in meters to a clean human-readable string (`m` or `km`).
  static String formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    return '${(meters / 1000).toStringAsFixed(2)} km';
  }

  static double _toRadians(double degrees) => degrees * (math.pi / 180.0);
}
