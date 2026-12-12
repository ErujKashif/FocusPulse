import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/places_provider.dart';
import '../services/location_service.dart';
import '../utils/constants.dart';
import '../widgets/bookish_background.dart';
import '../widgets/custom_lottie.dart';
import '../widgets/empty_error_view.dart';
import '../widgets/place_card.dart';
import 'place_detail_screen.dart';

/// Nearby Study Places screen powered by Geolocator + Google Places / Overpass API
/// with Haversine ascending distance sort, real-time keyword search, and filters.
class PlacesScreen extends StatefulWidget {
  const PlacesScreen({super.key});

  @override
  State<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends State<PlacesScreen> {
  final _searchCtrl = TextEditingController();
  bool _initialFetchTriggered = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialFetchTriggered) {
      _initialFetchTriggered = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final provider = context.read<PlacesProvider>();
        if (!provider.hasLoadedPlaces && !provider.isLoading) {
          provider.loadNearbyPlaces();
        }
      });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final places = context.watch<PlacesProvider>();
    final filtered = places.filteredPlaces;

    return BookishBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
        title: const Text('Nearby Study Places'),
        actions: [
          IconButton(
            tooltip: 'Refresh GPS & Places',
            onPressed: places.isLoading ? null : places.loadNearbyPlaces,
            icon: const Icon(Icons.my_location_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: places.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Search libraries, study centres, cafés...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: places.searchQuery.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          places.setSearchQuery('');
                        },
                        icon: const Icon(Icons.clear_rounded),
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: PlaceCategory.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = PlaceCategory.values[index];
                final selected = places.selectedCategory == cat;
                return FilterChip(
                  avatar: Icon(cat.icon, size: 16),
                  label: Text(cat.label),
                  selected: selected,
                  onSelected: (_) => places.setCategory(cat),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _buildBody(context, places, filtered),
          ),
        ],
      ),
    ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    PlacesProvider places,
    List filtered,
  ) {
    if (places.isLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomLottie.loadingDots(size: 72),
            const SizedBox(height: 12),
            const Text('Finding quiet study spots near you...'),
          ],
        ),
      );
    }

    if (places.errorMessage != null) {
      final locErr = places.locationErrorType;
      String? secondaryLabel;
      VoidCallback? secondaryAction;

      if (locErr == LocationErrorType.serviceDisabled) {
        secondaryLabel = 'Open GPS Settings';
        secondaryAction = places.openLocationSettings;
      } else if (locErr == LocationErrorType.permissionDeniedForever) {
        secondaryLabel = 'Open App Settings';
        secondaryAction = places.openAppSettings;
      }

      return EmptyErrorView(
        title: places.isNetworkError
            ? 'Connection Issue'
            : (locErr != null ? 'Location Required' : 'Could Not Load Places'),
        message: places.errorMessage!,
        icon: places.isNetworkError
            ? Icons.wifi_off_rounded
            : Icons.location_off_rounded,
        primaryActionLabel: 'Try Again',
        onPrimaryAction: places.loadNearbyPlaces,
        secondaryActionLabel: secondaryLabel,
        onSecondaryAction: secondaryAction,
      );
    }

    if (filtered.isEmpty) {
      return EmptyErrorView(
        title: 'No matching study spots',
        message: places.searchQuery.isNotEmpty ||
                places.selectedCategory != PlaceCategory.all
            ? 'Try clearing your search or switching category filters.'
            : 'No libraries, study centres, or cafés were found within 5 km.',
        useLottieEmpty: true,
        primaryActionLabel: 'Refresh Nearby',
        onPrimaryAction: places.loadNearbyPlaces,
      );
    }

    return RefreshIndicator(
      onRefresh: places.loadNearbyPlaces,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        itemCount: filtered.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final place = filtered[index];
          return PlaceCard(
            place: place,
            isFavourite: places.isFavourite(place.id),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PlaceDetailScreen(place: place),
                ),
              );
            },
            onToggleFavourite: () => places.toggleFavourite(place),
          );
        },
      ),
    );
  }
}
