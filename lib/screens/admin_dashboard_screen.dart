import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/review_model.dart';
import '../models/user_model.dart';
import '../widgets/bookish_background.dart';

/// Admin Dashboard for whole-app analytics and review moderation.
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final db = FirebaseFirestore.instance;

    return BookishBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
        title: const Text('Admin Analytics & Reviews'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: db.collection('users').snapshots(),
                builder: (context, userSnap) {
                  final users = userSnap.data?.docs
                          .map(UserModel.fromFirestore)
                          .toList() ??
                      [];
                  final totalMinutes =
                      users.fold<int>(0, (s, u) => s + u.totalMinutes);
                  final totalSessions =
                      users.fold<int>(0, (s, u) => s + u.totalSessions);

                  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: db.collectionGroup('reviews').snapshots(),
                    builder: (context, revSnap) {
                      final reviews = revSnap.data?.docs
                              .map(ReviewModel.fromFirestore)
                              .toList() ??
                          [];
                      final avgRating = reviews.isEmpty
                          ? 0.0
                          : reviews.fold<int>(0, (s, r) => s + r.rating) /
                              reviews.length;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              _AdminStat(
                                label: 'Total Students',
                                value: '${users.length}',
                                icon: Icons.people_alt_rounded,
                                color: theme.colorScheme.primary,
                              ),
                              _AdminStat(
                                label: 'Focus Minutes',
                                value: '$totalMinutes m',
                                icon: Icons.timer_rounded,
                                color: theme.colorScheme.secondary,
                              ),
                              _AdminStat(
                                label: 'Sessions',
                                value: '$totalSessions',
                                icon: Icons.check_circle_rounded,
                                color: const Color(0xFF8B5CF6),
                              ),
                              _AdminStat(
                                label: 'Reviews (${avgRating.toStringAsFixed(1)}★)',
                                value: '${reviews.length}',
                                icon: Icons.rate_review_rounded,
                                color: theme.colorScheme.tertiary,
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Review Moderation Queue',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (reviews.isEmpty)
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.all(18),
                                child: Text('No student reviews submitted yet.'),
                              ),
                            )
                          else
                            ...revSnap.data!.docs.map((doc) {
                              final review = ReviewModel.fromFirestore(doc);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Card(
                                  child: ListTile(
                                    title: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            review.authorName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '${review.rating} ★',
                                          style: TextStyle(
                                            color: theme.colorScheme.tertiary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 4),
                                        Text(review.comment),
                                        if (review.createdAt != null) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            DateFormat.yMMMd()
                                                .add_jm()
                                                .format(review.createdAt!),
                                            style: theme.textTheme.labelSmall,
                                          ),
                                        ],
                                      ],
                                    ),
                                    trailing: IconButton(
                                      tooltip: 'Delete Review',
                                      icon: Icon(
                                        Icons.delete_outline_rounded,
                                        color: theme.colorScheme.error,
                                      ),
                                      onPressed: () => doc.reference.delete(),
                                    ),
                                  ),
                                ),
                              );
                            }),
                        ],
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}

class _AdminStat extends StatelessWidget {
  const _AdminStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 165,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 8),
              Text(
                value,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
