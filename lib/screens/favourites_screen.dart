import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/places_provider.dart';
import '../widgets/bookish_background.dart';
import '../widgets/empty_error_view.dart';
import '../widgets/place_card.dart';
import 'place_detail_screen.dart';

/// Displays saved favourite study spots from Firestore offline-persisted cache.
class FavouritesScreen extends StatelessWidget {
  const FavouritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final places = context.watch<PlacesProvider>();
    final favourites = places.favourites;

    return BookishBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
        title: const Text('Saved Favourites'),
      ),
      body: favourites.isEmpty
          ? const EmptyErrorView(
              title: 'No Saved Study Spots Yet',
              message:
                  'Tap the heart icon on any library, study centre, or café to access it offline here.',
              useLottieEmpty: true,
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: favourites.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final place = favourites[index];
                return PlaceCard(
                  place: place,
                  isFavourite: true,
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
    ),
    );
  }
}
