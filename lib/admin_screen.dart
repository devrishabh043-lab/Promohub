import 'package:flutter/material.dart';
import '../models/promotion.dart';
import '../models/promotion_report.dart';
import '../services/promotion_service.dart';
import '../theme/app_theme.dart';
import '../widgets/state_views.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final promotionService = PromotionService();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Admin Approval & Moderation',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          bottom: const TabBar(
            indicatorColor: AppColors.vibrantPurple,
            tabs: [
              Tab(text: 'Promotions Queue'),
              Tab(text: 'User Reports'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _PromotionsModerationTab(service: promotionService),
            _ReportsModerationTab(service: promotionService),
          ],
        ),
      ),
    );
  }
}

class _PromotionsModerationTab extends StatelessWidget {
  final PromotionService service;
  const _PromotionsModerationTab({required this.service});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Promotion>>(
      stream: service.streamAllPromotionsForAdmin(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingStateView(message: 'Loading moderation queue...');
        }
        if (snapshot.hasError) {
          return ErrorStateView(details: '${snapshot.error}');
        }

        final list = snapshot.data ?? [];
        if (list.isEmpty) {
          return const EmptyStateView(
            icon: Icons.verified_outlined,
            title: 'Queue Empty',
            subtitle: 'No promotions submitted yet.',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final promo = list[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 14),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            promo.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Chip(
                          label: Text(promo.status.label),
                          backgroundColor: AppColors.surfaceElevated,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${promo.category} • By ${promo.creatorName} • Reports: ${promo.reportCount}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      promo.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            minimumSize: const Size(110, 38),
                          ),
                          onPressed: promo.status == PromotionStatus.approved
                              ? null
                              : () => service.updatePromotionStatus(
                                    promotionId: promo.id,
                                    status: PromotionStatus.approved,
                                  ),
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text('Approve'),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.warning,
                            side: const BorderSide(color: AppColors.warning),
                          ),
                          onPressed: promo.status == PromotionStatus.rejected
                              ? null
                              : () => service.updatePromotionStatus(
                                    promotionId: promo.id,
                                    status: PromotionStatus.rejected,
                                  ),
                          icon: const Icon(Icons.block, size: 16),
                          label: const Text('Reject'),
                        ),
                        FilterChip(
                          label: const Text('Featured'),
                          selected: promo.isFeatured,
                          onSelected: (val) => service.toggleFeatured(
                            promotionId: promo.id,
                            isFeatured: val,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Delete Promotion',
                          icon: const Icon(
                            Icons.delete_outline,
                            color: AppColors.danger,
                          ),
                          onPressed: () => service.deletePromotion(promo.id),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _ReportsModerationTab extends StatelessWidget {
  final PromotionService service;
  const _ReportsModerationTab({required this.service});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<PromotionReport>>(
      stream: service.streamReportsForAdmin(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingStateView(message: 'Loading reports...');
        }
        if (snapshot.hasError) {
          return ErrorStateView(details: '${snapshot.error}');
        }

        final reports = snapshot.data ?? [];
        if (reports.isEmpty) {
          return const EmptyStateView(
            icon: Icons.shield_outlined,
            title: 'No Reports',
            subtitle: 'No inappropriate promotions have been reported.',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: reports.length,
          itemBuilder: (context, index) {
            final rep = reports[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: Icon(
                  rep.resolved
                      ? Icons.check_circle_outline
                      : Icons.flag_rounded,
                  color: rep.resolved ? AppColors.success : AppColors.danger,
                ),
                title: Text(
                  rep.promotionTitle,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'Reason: ${rep.reason}\nBy: ${rep.reporterEmail}',
                ),
                isThreeLine: true,
                trailing: rep.resolved
                    ? const Text(
                        'Resolved',
                        style: TextStyle(color: AppColors.success),
                      )
                    : TextButton(
                        onPressed: () => service.resolveReport(rep.id),
                        child: const Text('Mark Resolved'),
                      ),
              ),
            );
          },
        );
      },
    );
  }
}
