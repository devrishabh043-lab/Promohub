import 'package:flutter/material.dart';
import '../models/promotion.dart';
import '../services/promotion_service.dart';
import '../theme/app_theme.dart';
import '../widgets/promotion_card.dart';
import '../widgets/state_views.dart';
import 'promotion_details_screen.dart';

class ExploreScreen extends StatefulWidget {
  final String currentUserId;
  final String initialCategory;

  const ExploreScreen({
    super.key,
    required this.currentUserId,
    this.initialCategory = 'All',
  });

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _promotionService = PromotionService();
  final _searchController = TextEditingController();
  late String _selectedCategory;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
  }

  @override
  void didUpdateWidget(covariant ExploreScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialCategory != widget.initialCategory) {
      setState(() => _selectedCategory = widget.initialCategory);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filterChips = ['All', ...PromotionCategories.all];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Explore Promotions',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search channels, brands, logos, creators...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: filterChips.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = filterChips[index];
                final isSelected = _selectedCategory == category;
                return ChoiceChip(
                  label: Text(category),
                  selected: isSelected,
                  selectedColor: AppColors.primaryPurple,
                  backgroundColor: AppColors.surface,
                  side: BorderSide(
                    color: isSelected
                        ? AppColors.primaryPurple
                        : AppColors.border,
                  ),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : AppColors.textSecondary,
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.normal,
                  ),
                  onSelected: (_) =>
                      setState(() => _selectedCategory = category),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: StreamBuilder<List<Promotion>>(
              stream: _promotionService.streamApprovedPromotions(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingStateView(
                    message: 'Searching promotions...',
                  );
                }

                if (snapshot.hasError) {
                  return ErrorStateView(
                    details: '${snapshot.error}',
                    onRetry: () => setState(() {}),
                  );
                }

                final query = _searchController.text.trim().toLowerCase();
                final all = snapshot.data ?? [];
                final filtered = all.where((p) {
                  final matchesCat = _selectedCategory == 'All' ||
                      p.category == _selectedCategory;
                  final matchesQuery = query.isEmpty ||
                      p.title.toLowerCase().contains(query) ||
                      p.description.toLowerCase().contains(query) ||
                      p.creatorName.toLowerCase().contains(query) ||
                      p.category.toLowerCase().contains(query);
                  return matchesCat && matchesQuery;
                }).toList();

                if (filtered.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.search_off_rounded,
                    title: 'No Matching Promotions',
                    subtitle:
                        'Try adjusting your search keywords or selecting a different category.',
                    actionLabel: 'Reset Filters',
                    onAction: () {
                      _searchController.clear();
                      setState(() => _selectedCategory = 'All');
                    },
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final promo = filtered[index];
                    return PromotionCard(
                      promotion: promo,
                      currentUserId: widget.currentUserId,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PromotionDetailsScreen(
                              promotionId: promo.id,
                              currentUserId: widget.currentUserId,
                            ),
                          ),
                        );
                      },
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
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
