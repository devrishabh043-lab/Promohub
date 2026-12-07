import 'package:flutter/material.dart';
import '../models/promotion.dart';
import '../services/promotion_service.dart';
import '../widgets/promotion_card.dart';
import '../widgets/state_views.dart';
import 'promotion_details_screen.dart';

class SavedScreen extends StatelessWidget {
  final String currentUserId;
  final VoidCallback onExploreTap;

  const SavedScreen({
    super.key,
    required this.currentUserId,
    required this.onExploreTap,
  });

  @override
  Widget build(BuildContext context) {
    final promotionService = PromotionService();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Saved Promotions',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: StreamBuilder<List<Promotion>>(
        stream: promotionService.streamSavedPromotions(currentUserId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingStateView(
              message: 'Loading saved promotions...',
            );
          }

          if (snapshot.hasError) {
            return ErrorStateView(details: '${snapshot.error}');
          }

          final savedList = snapshot.data ?? [];

          if (savedList.isEmpty) {
            return EmptyStateView(
              icon: Icons.bookmark_border_rounded,
              title: 'No Saved Promotions',
              subtitle:
                  'Tap the bookmark icon on any promotion card to save it here for quick access.',
              actionLabel: 'Explore Promotions',
              onAction: onExploreTap,
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: savedList.length,
            itemBuilder: (context, index) {
              final promo = savedList[index];
              return PromotionCard(
                promotion: promo,
                currentUserId: currentUserId,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PromotionDetailsScreen(
                        promotionId: promo.id,
                        currentUserId: currentUserId,
                      ),
                    ),
                  );
                },
                onToggleLike: () => promotionService.toggleLike(
                  promotionId: promo.id,
                  uid: currentUserId,
                  currentlyLiked: promo.isLikedBy(currentUserId),
                ),
                onToggleSave: () => promotionService.toggleSave(
                  promotionId: promo.id,
                  uid: currentUserId,
                  currentlySaved: promo.isSavedBy(currentUserId),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
