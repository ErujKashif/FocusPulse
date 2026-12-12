import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/place_model.dart';
import '../services/firestore_service.dart';
import '../services/location_service.dart';
import '../services/places_service.dart';
import '../utils/constants.dart';
import '../utils/haversine.dart';

/// Manages nearby study places discovery, Haversine distance sorting,
/// keyword search, category filters, and offline-capable favourites.
class PlacesProvider extends ChangeNotifier {
  PlacesProvider({
    LocationService? locationService,
    PlacesService? placesService,
    FirestoreService? firestoreService,
  })  : _locationService = locationService ?? LocationService(),
        _placesService = placesService ?? PlacesService(),
        _firestoreService = firestoreService ?? FirestoreService();

  final LocationService _locationService;
  final PlacesService _placesService;
  final FirestoreService _firestoreService;

  List<PlaceModel> _allPlaces = [];
  List<PlaceModel> _favourites = [];
  PlaceCategory _selectedCategory = PlaceCategory.all;
  String _searchQuery = '';
  double? _userLat;
  double? _userLng;

  bool _isLoading = false;
  String? _errorMessage;
  LocationErrorType? _locationErrorType;
  bool _isNetworkError = false;

  StreamSubscription<List<PlaceModel>>? _favSub;
  String? _boundUid;

  List<PlaceModel> get favourites => _favourites;
  PlaceCategory get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;
  double? get userLat => _userLat;
  double? get userLng => _userLng;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  LocationErrorType? get locationErrorType => _locationErrorType;
  bool get isNetworkError => _isNetworkError;
  bool get hasLoadedPlaces => _allPlaces.isNotEmpty;

  Set<String> get favouriteIds => _favourites.map((p) => p.id).toSet();

  bool isFavourite(String placeId) => favouriteIds.contains(placeId);

  List<PlaceModel> get filteredPlaces {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = _allPlaces.where((place) {
      final matchesCategory = _selectedCategory == PlaceCategory.all ||
          place.category == _selectedCategory;
      final matchesQuery = q.isEmpty ||
          place.name.toLowerCase().contains(q) ||
          place.address.toLowerCase().contains(q) ||
          place.category.label.toLowerCase().contains(q);
      return matchesCategory && matchesQuery;
    }).toList();

    filtered.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    return filtered;
  }

  void bindUser(String? uid) {
    if (_boundUid == uid) return;
    _boundUid = uid;
    _favSub?.cancel();
    if (uid == null) {
      _favourites = [];
      notifyListeners();
      return;
    }
    _favSub = _firestoreService.streamFavourites(uid).listen((places) {
      _favourites = places.map((p) {
        if (_userLat != null && _userLng != null) {
          return p.copyWith(
            distanceMeters: Haversine.distanceMeters(
              _userLat!,
              _userLng!,
              p.latitude,
              p.longitude,
            ),
          );
        }
        return p;
      }).toList();
      notifyListeners();
    });
  }

  Future<void> loadNearbyPlaces() async {
    _isLoading = true;
    _errorMessage = null;
    _locationErrorType = null;
    _isNetworkError = false;
    notifyListeners();

    try {
      final position = await _locationService.getCurrentPosition();
      _userLat = position.latitude;
      _userLng = position.longitude;

      final places = await _placesService.fetchNearbyPlaces(
        latitude: position.latitude,
        longitude: position.longitude,
      );
      _allPlaces = places;
    } on LocationFailure catch (e) {
      _errorMessage = e.message;
      _locationErrorType = e.type;
    } on PlacesApiException catch (e) {
      _errorMessage = e.message;
      _isNetworkError = e.isNetworkError;
    } catch (e) {
      _errorMessage = 'Unexpected error loading nearby study spots: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setCategory(PlaceCategory category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<bool> toggleFavourite(PlaceModel place) async {
    final uid = _boundUid ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;
    if (_boundUid == null) {
      bindUser(uid);
    }
    final currentlyFav = isFavourite(place.id);
    if (currentlyFav) {
      _favourites = _favourites.where((p) => p.id != place.id).toList();
    } else {
      _favourites = [place, ..._favourites];
    }
    notifyListeners();
    try {
      return await _firestoreService.toggleFavourite(uid: uid, place: place);
    } catch (_) {
      return !currentlyFav;
    }
  }

  Future<void> openLocationSettings() async {
    await _locationService.openLocationSettings();
  }

  Future<void> openAppSettings() async {
    await _locationService.openAppSettings();
  }

  @override
  void dispose() {
    _favSub?.cancel();
    super.dispose();
  }
}
