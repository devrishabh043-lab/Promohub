import 'package:flutter/material.dart';
import '../models/promotion.dart';
import '../services/promotion_service.dart';
import '../theme/app_theme.dart';
import '../widgets/promotion_card.dart';
import '../widgets/state_views.dart';
import 'promotion_details_screen.dart';

class HomeScreen extends StatefulWidget {
  final String currentUserId;
  final VoidCallback onNavigateToAdd;
  final ValueChanged<String> onSelectCategoryExplore;

  const HomeScreen({
    super.key,
    required this.currentUserId,
    required this.onNavigateToAdd,
    required this.onSelectCategoryExplore,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _promotionService = PromotionService();

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'YouTube Channels':
        return Icons.smart_display_rounded;
      case 'Logos':
        return Icons.design_services_rounded;
      case 'Brands':
        return Icons.verified_rounded;
      case 'Businesses':
        return Icons.storefront_rounded;
      default:
        return Icons.share_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primaryPurple.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.hub_rounded,
                color: AppColors.vibrantPurple,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'PROMOHUB',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 1.8,
                fontSize: 20,
              ),
            ),
          ],
        ),
      ),
      body: StreamBuilder<List<Promotion>>(
        stream: _promotionService.streamApprovedPromotions(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingStateView(
              message: 'Loading featured promotions...',
            );
          }

          if (snapshot.hasError) {
            return ErrorStateView(
              title: 'Unable to load promotions',
              details: '${snapshot.error}',
              onRetry: () => setState(() {}),
            );
          }

          final promotions = snapshot.data ?? [];
          final featured = promotions.where((p) => p.isFeatured).toList();
          final spotlight =
              featured.isNotEmpty ? featured : promotions.take(5).toList();

          return RefreshIndicator(
            color: AppColors.primaryPurple,
            onRefresh: () async => setState(() {}),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                _heroBanner(),
                const SizedBox(height: 22),
                const Text(
                  'Categories',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 86,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: PromotionCategories.all.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final cat = PromotionCategories.all[index];
                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => widget.onSelectCategoryExplore(cat),
                        child: Container(
                          width: 118,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _categoryIcon(cat),
                                color: AppColors.vibrantPurple,
                                size: 24,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                cat,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      featured.isNotEmpty
                          ? 'Featured Promotions'
                          : 'Latest Approved Promotions',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${promotions.length} live',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (promotions.isEmpty)
                  EmptyStateView(
                    icon: Icons.campaign_outlined,
                    title: 'No Approved Promotions Yet',
                    subtitle:
                        'Submit your YouTube channel, logo, brand, or business. Once approved by an admin, it appears here.',
                    actionLabel: 'Create First Promotion',
                    onAction: widget.onNavigateToAdd,
                  )
                else
                  ...spotlight.map(
                    (promo) => PromotionCard(
                      promotion: promo,
                      currentUserId: widget.currentUserId,
                      onTap: () => _openDetails(promo.id),
                      onToggleLike: () => _promotionService.toggleLike(
                        promotionId: promo.id,
                        uid: widget.currentUserId,
                        currentlyLiked: promo.isLikedBy(widget.currentUserId),
                      ),
                      onToggleSave: () => _promotionService.toggleSave(
                        promotionId: promo.id,
                        uid: widget.currentUserId,
                        currentlySaved: promo.isSavedBy(widget.currentUserId),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _heroBanner() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [AppColors.deepPurple, Color(0xFF1F1638)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: AppColors.primaryPurple.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'DISCOVER & PROMOTE',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
              color: AppColors.vibrantPurple,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Elevate Your Channel, Brand & Digital Presence',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Every promotion is admin-verified for authentic creators and businesses.',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 180,
            height: 42,
            child: ElevatedButton.icon(
              onPressed: widget.onNavigateToAdd,
              icon: const Icon(Icons.add_circle_outline, size: 18),
              label: const Text('Submit Promo'),
            ),
          ),
        ],
      ),
    );
  }

  void _openDetails(String promotionId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PromotionDetailsScreen(
          promotionId: promotionId,
          currentUserId: widget.currentUserId,
        ),
      ),
    );
  }
}
