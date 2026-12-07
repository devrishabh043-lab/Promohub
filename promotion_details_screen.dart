import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/promotion.dart';
import '../services/promotion_service.dart';
import '../theme/app_theme.dart';
import '../widgets/state_views.dart';

class PromotionDetailsScreen extends StatefulWidget {
  final String promotionId;
  final String currentUserId;

  const PromotionDetailsScreen({
    super.key,
    required this.promotionId,
    required this.currentUserId,
  });

  @override
  State<PromotionDetailsScreen> createState() => _PromotionDetailsScreenState();
}

class _PromotionDetailsScreenState extends State<PromotionDetailsScreen> {
  final _promotionService = PromotionService();

  Future<void> _launchExternalLink(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) {
      _showSnack('Invalid URL format.', isError: true);
      return;
    }
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      _showSnack('Could not open link: $url', isError: true);
    }
  }

  Future<void> _contactPromoter(Promotion promotion) async {
    final contact = promotion.contactDetails.isNotEmpty
        ? promotion.contactDetails
        : promotion.creatorEmail;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Contact Promoter',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Reach out to ${promotion.creatorName} regarding "${promotion.title}".',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.alternate_email_rounded,
                    color: AppColors.vibrantPurple,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      contact,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copy contact',
                    icon: const Icon(Icons.copy_rounded, size: 20),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: contact));
                      Navigator.pop(ctx);
                      _showSnack('Contact details copied to clipboard.');
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (contact.contains('@') && !contact.startsWith('@'))
              ElevatedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  final mailUri = Uri(
                    scheme: 'mailto',
                    path: contact,
                    queryParameters: {
                      'subject': 'PROMOHUB Inquiry: ${promotion.title}',
                    },
                  );
                  await launchUrl(mailUri);
                },
                icon: const Icon(Icons.email_outlined),
                label: const Text('Send Email'),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showReportDialog(Promotion promotion) async {
    final reasonController = TextEditingController();
    String selectedPreset = 'Spam or misleading promotion';
    final presets = [
      'Spam or misleading promotion',
      'Inappropriate or offensive content',
      'Broken or malicious external link',
      'Copyright or trademark infringement',
      'Other',
    ];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Report Promotion'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Help keep PROMOHUB safe. Select a reason below:',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedPreset,
                  isExpanded: true,
                  dropdownColor: AppColors.surfaceElevated,
                  items: presets
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setDialogState(() => selectedPreset = val);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Additional details (optional)...',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                minimumSize: const Size(110, 42),
              ),
              onPressed: () async {
                final extra = reasonController.text.trim();
                final finalReason = extra.isEmpty
                    ? selectedPreset
                    : '$selectedPreset — $extra';
                Navigator.pop(ctx);
                try {
                  final reporterEmail =
                      FirebaseAuth.instance.currentUser?.email ?? '';
                  await _promotionService.reportPromotion(
                    promotion: promotion,
                    reporterId: widget.currentUserId,
                    reporterEmail: reporterEmail,
                    reason: finalReason,
                  );
                  if (!mounted) return;
                  _showSnack('Report submitted for admin review.');
                } catch (e) {
                  if (!mounted) return;
                  _showSnack('Could not submit report: $e', isError: true);
                }
              },
              child: const Text('Submit Report'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? AppColors.danger : AppColors.surfaceElevated,
        content: Text(msg, style: const TextStyle(color: Colors.white)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Promotion?>(
      stream: _promotionService.streamSinglePromotion(widget.promotionId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingStateView());
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(),
            body: ErrorStateView(details: '${snapshot.error}'),
          );
        }

        final promo = snapshot.data;
        if (promo == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyStateView(
              icon: Icons.hide_image_outlined,
              title: 'Promotion Not Found',
              subtitle: 'This promotion may have been removed.',
            ),
          );
        }

        final liked = promo.isLikedBy(widget.currentUserId);
        final saved = promo.isSavedBy(widget.currentUserId);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Promotion Details'),
            actions: [
              IconButton(
                tooltip: 'Report inappropriate promotion',
                icon: const Icon(Icons.flag_outlined, color: AppColors.danger),
                onPressed: () => _showReportDialog(promo),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: promo.imageUrl.isNotEmpty
                      ? Image.network(
                          promo.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: AppColors.surfaceElevated,
                            child: const Icon(
                              Icons.campaign_rounded,
                              size: 54,
                              color: AppColors.vibrantPurple,
                            ),
                          ),
                        )
                      : Container(
                          color: AppColors.surfaceElevated,
                          child: const Icon(
                            Icons.campaign_rounded,
                            size: 54,
                            color: AppColors.vibrantPurple,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(
                    backgroundColor: AppColors.primaryPurple.withValues(alpha: 0.18),
                    side: const BorderSide(color: AppColors.primaryPurple),
                    label: Text(
                      promo.category,
                      style: const TextStyle(
                        color: AppColors.vibrantPurple,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (promo.isFeatured)
                    const Chip(
                      backgroundColor: AppColors.deepPurple,
                      label: Text('Featured'),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                promo.title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Published by ${promo.creatorName} • ${DateFormat.yMMMd().format(promo.createdAt)}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(
                          color: liked
                              ? AppColors.vibrantPurple
                              : AppColors.border,
                        ),
                      ),
                      onPressed: () => _promotionService.toggleLike(
                        promotionId: promo.id,
                        uid: widget.currentUserId,
                        currentlyLiked: liked,
                      ),
                      icon: Icon(
                        liked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: liked
                            ? AppColors.vibrantPurple
                            : AppColors.textSecondary,
                      ),
                      label: Text('${promo.likeCount} Likes'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(
                          color: saved
                              ? AppColors.primaryPurple
                              : AppColors.border,
                        ),
                      ),
                      onPressed: () => _promotionService.toggleSave(
                        promotionId: promo.id,
                        uid: widget.currentUserId,
                        currentlySaved: saved,
                      ),
                      icon: Icon(
                        saved
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        color: saved
                            ? AppColors.primaryPurple
                            : AppColors.textSecondary,
                      ),
                      label: Text(saved ? 'Saved' : 'Save'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const Text(
                'About This Promotion',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                promo.description,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => _launchExternalLink(promo.linkUrl),
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('VISIT WEBSITE / YOUTUBE'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52),
                  side: const BorderSide(color: AppColors.primaryPurple),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => _contactPromoter(promo),
                icon: const Icon(Icons.mail_outline_rounded),
                label: const Text('CONTACT PROMOTER'),
              ),
            ],
          ),
        );
      },
    );
  }
}
