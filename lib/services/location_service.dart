import 'dart:async';
import 'package:geolocator/geolocator.dart';

enum LocationErrorType {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  unknown,
}

class LocationFailure implements Exception {
  const LocationFailure(this.type, this.message);

  final LocationErrorType type;
  final String message;

  @override
  String toString() => message;
}

/// Handles GPS service checks, runtime permissions, and coordinate retrieval.
class LocationService {
  Future<Position> getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationFailure(
        LocationErrorType.serviceDisabled,
        'Location services (GPS) are turned off. Please enable GPS to find nearby study places.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw const LocationFailure(
          LocationErrorType.permissionDenied,
          'Location permission was denied. Grant permission to discover study spots near you.',
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationFailure(
        LocationErrorType.permissionDeniedForever,
        'Location permission is permanently denied. Open app settings to allow location access.',
      );
    }

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } on TimeoutException {
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) return lastKnown;
      throw const LocationFailure(
        LocationErrorType.unknown,
        'GPS timed out while fetching your location. Please try again outdoors or near a window.',
      );
    } catch (e) {
      throw LocationFailure(
        LocationErrorType.unknown,
        'Unable to read your location: $e',
      );
    }
  }

  Future<bool> openAppSettings() => Geolocator.openAppSettings();
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}
