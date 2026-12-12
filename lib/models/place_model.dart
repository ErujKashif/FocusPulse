import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/constants.dart';

/// Represents a nearby library, study centre, or café with Haversine distance.
class PlaceModel {
  const PlaceModel({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.category,
    required this.distanceMeters,
    this.isOpen,
    this.rating,
    this.userRatingCount,
    this.openingHoursText,
    this.source = 'api',
  });

  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final PlaceCategory category;
  final double distanceMeters;
  final bool? isOpen;
  final double? rating;
  final int? userRatingCount;
  final String? openingHoursText;
  final String source;

  PlaceModel copyWith({
    double? distanceMeters,
    double? rating,
    int? userRatingCount,
  }) {
    return PlaceModel(
      id: id,
      name: name,
      address: address,
      latitude: latitude,
      longitude: longitude,
      category: category,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      isOpen: isOpen,
      rating: rating ?? this.rating,
      userRatingCount: userRatingCount ?? this.userRatingCount,
      openingHoursText: openingHoursText,
      source: source,
    );
  }

  factory PlaceModel.fromMap(Map<String, dynamic> map) {
    final categoryName = map['category'] as String? ?? 'studyCentre';
    final category = PlaceCategory.values.firstWhere(
      (c) => c.name == categoryName,
      orElse: () => PlaceCategory.studyCentre,
    );

    return PlaceModel(
      id: (map['id'] as String?) ?? '',
      name: (map['name'] as String?) ?? 'Study Spot',
      address: (map['address'] as String?) ?? 'Address unavailable',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      category: category,
      distanceMeters: (map['distanceMeters'] as num?)?.toDouble() ?? 0.0,
      isOpen: map['isOpen'] as bool?,
      rating: (map['rating'] as num?)?.toDouble(),
      userRatingCount: (map['userRatingCount'] as num?)?.toInt(),
      openingHoursText: map['openingHoursText'] as String?,
      source: (map['source'] as String?) ?? 'saved',
    );
  }

  factory PlaceModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    return PlaceModel.fromMap({...data, 'id': doc.id});
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'category': category.name,
      'distanceMeters': distanceMeters,
      'isOpen': isOpen,
      'rating': rating,
      'userRatingCount': userRatingCount,
      'openingHoursText': openingHoursText,
      'source': source,
      'savedAt': FieldValue.serverTimestamp(),
    };
  }
}
