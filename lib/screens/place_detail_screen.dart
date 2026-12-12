import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/place_model.dart';
import '../models/review_model.dart';
import '../providers/auth_provider.dart';
import '../providers/places_provider.dart';
import '../services/firestore_service.dart';
import '../utils/haversine.dart';
import '../widgets/bookish_background.dart';

/// Place details screen with Haversine distance, open status, favourite toggle,
/// validated review submission form, and live Firestore reviews stream.
class PlaceDetailScreen extends StatefulWidget {
  const PlaceDetailScreen({
    super.key,
    required this.place,
  });

  final PlaceModel place;

  @override
  State<PlaceDetailScreen> createState() => _PlaceDetailScreenState();
}

class _PlaceDetailScreenState extends State<PlaceDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _commentCtrl = TextEditingController();
  final _firestoreService = FirestoreService();

  int _selectedStars = 5;
  bool _submitting = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final uid = auth.firebaseUser?.uid;
    if (uid == null) return;

    setState(() => _submitting = true);
    try {
      await _firestoreService.addReview(
        place: widget.place,
        uid: uid,
        authorName: auth.userProfile?.displayName ??
            auth.firebaseUser?.displayName ??
            'Student',
        rating: _selectedStars,
        comment: _commentCtrl.text,
      );
      _commentCtrl.clear();
      setState(() => _selectedStars = 5);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Review posted! Thank you for sharing.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not post review: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final places = context.watch<PlacesProvider>();
    final isFav = places.isFavourite(widget.place.id);

    return BookishBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
        title: Text(widget.place.name),
        actions: [
          IconButton(
            tooltip: isFav ? 'Remove Favourite' : 'Save Favourite',
            onPressed: () => places.toggleFavourite(widget.place),
            icon: Icon(
              isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: isFav ? const Color(0xFFF43F5E) : null,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<List<ReviewModel>>(
          stream: _firestoreService.streamReviews(widget.place.id),
          builder: (context, snapshot) {
            final reviews = snapshot.data ?? [];
            final avgRating = reviews.isNotEmpty
                ? reviews.fold<int>(0, (sum, r) => sum + r.rating) /
                    reviews.length
                : widget.place.rating;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  widget.place.category.icon,
                                  color: theme.colorScheme.primary,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.place.name,
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      widget.place.category.label,
                                      style:
                                          theme.textTheme.labelMedium?.copyWith(
                                        color: theme.colorScheme.secondary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _InfoRow(
                            icon: Icons.place_outlined,
                            text: widget.place.address,
                          ),
                          const SizedBox(height: 8),
                          _InfoRow(
                            icon: Icons.directions_walk_rounded,
                            text:
                                '${Haversine.formatDistance(widget.place.distanceMeters)} away (Haversine exact)',
                          ),
                          if (widget.place.isOpen != null ||
                              widget.place.openingHoursText != null) ...[
                            const SizedBox(height: 8),
                            _InfoRow(
                              icon: Icons.schedule_rounded,
                              text: widget.place.isOpen != null
                                  ? (widget.place.isOpen!
                                      ? 'Open Now'
                                      : 'Currently Closed')
                                  : 'Hours: ${widget.place.openingHoursText}',
                            ),
                          ],
                          const SizedBox(height: 8),
                          _InfoRow(
                            icon: Icons.star_rounded,
                            iconColor: theme.colorScheme.tertiary,
                            text: avgRating != null
                                ? '${avgRating.toStringAsFixed(1)} / 5.0 (${reviews.length} FocusPulse reviews)'
                                : 'No ratings yet — be the first to review!',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Write a Study Spot Review',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: List.generate(5, (index) {
                                final starValue = index + 1;
                                return IconButton(
                                  onPressed: () {
                                    setState(() => _selectedStars = starValue);
                                  },
                                  icon: Icon(
                                    starValue <= _selectedStars
                                        ? Icons.star_rounded
                                        : Icons.star_border_rounded,
                                    color: theme.colorScheme.tertiary,
                                    size: 30,
                                  ),
                                );
                              }),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _commentCtrl,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                hintText:
                                    'Share Wi-Fi speed, noise level, or power outlet availability...',
                              ),
                              validator: (val) {
                                final trimmed = val?.trim() ?? '';
                                if (trimmed.length < 5) {
                                  return 'Please write at least 5 characters.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: FilledButton.icon(
                                onPressed: _submitting ? null : _submitReview,
                                icon: const Icon(Icons.send_rounded, size: 18),
                                label: Text(
                                  _submitting ? 'Posting...' : 'Submit Review',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Student Reviews (${reviews.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (reviews.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Text(
                          'No reviews yet. Share how productive this spot is!',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    )
                  else
                    ...reviews.map(
                      (review) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        review.authorName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: List.generate(
                                        review.rating,
                                        (_) => Icon(
                                          Icons.star_rounded,
                                          size: 16,
                                          color: theme.colorScheme.tertiary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(review.comment),
                                if (review.createdAt != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    DateFormat.yMMMd().format(review.createdAt!),
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.text,
    this.iconColor,
  });

  final IconData icon;
  final String text;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 18,
          color: iconColor ?? Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}
