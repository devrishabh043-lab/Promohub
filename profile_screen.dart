import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/app_user.dart';
import '../models/promotion.dart';
import '../services/auth_service.dart';
import '../services/promotion_service.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/promotion_card.dart';
import '../widgets/state_views.dart';
import 'admin_screen.dart';
import 'promotion_details_screen.dart';

class ProfileScreen extends StatefulWidget {
  final User firebaseUser;
  final AppUser? appUser;

  const ProfileScreen({
    super.key,
    required this.firebaseUser,
    required this.appUser,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _authService = AuthService();
  final _promotionService = PromotionService();

  Future<void> _editProfileDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(
      text: widget.appUser?.name ?? widget.firebaseUser.displayName ?? '',
    );
    final bioCtrl = TextEditingController(text: widget.appUser?.bio ?? '');
    final contactCtrl = TextEditingController(
      text: widget.appUser?.contactInfo ?? widget.firebaseUser.email ?? '',
    );

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Edit Profile'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  validator: Validators.validateName,
                  decoration: const InputDecoration(labelText: 'Display Name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: contactCtrl,
                  validator: Validators.validateContact,
                  decoration: const InputDecoration(
                    labelText: 'Contact Email / Handle',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: bioCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Bio'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(96, 42)),
            onPressed: () async {
              if (!(formKey.currentState?.validate() ?? false)) return;
              Navigator.pop(ctx);
              await _authService.updateUserProfile(
                uid: widget.firebaseUser.uid,
                name: nameCtrl.text,
                bio: bioCtrl.text,
                contactInfo: contactCtrl.text,
              );
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Profile updated.')),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = widget.firebaseUser.uid;
    final displayName =
        widget.appUser?.name ?? widget.firebaseUser.displayName ?? 'Promoter';
    final email = widget.firebaseUser.email ?? '';
    final isAdmin = widget.appUser?.isAdmin ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Edit Profile',
            icon: const Icon(Icons.edit_outlined),
            onPressed: _editProfileDialog,
          ),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => _authService.signOut(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: AppColors.primaryPurple,
                  child: Text(
                    displayName.isNotEmpty ? displayName[0].toUpperCase() : 'P',
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  displayName,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                if ((widget.appUser?.bio ?? '').isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    widget.appUser!.bio,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 13.5),
                  ),
                ],
                if (isAdmin) ...[
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.deepPurple,
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AdminScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.admin_panel_settings_rounded),
                    label: const Text('OPEN ADMIN APPROVAL PANEL'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'My Submitted Promotions',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Track whether your promotions are Pending, Approved, or Rejected.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          StreamBuilder<List<Promotion>>(
            stream: _promotionService.streamUserPromotions(uid),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: LoadingStateView(message: 'Loading your promotions...'),
                );
              }

              if (snapshot.hasError) {
                return ErrorStateView(details: '${snapshot.error}');
              }

              final mine = snapshot.data ?? [];
              if (mine.isEmpty) {
                return const EmptyStateView(
                  icon: Icons.campaign_outlined,
                  title: 'No Submissions Yet',
                  subtitle:
                      'Use the Add tab in the bottom bar to publish your first promotion.',
                );
              }

              return Column(
                children: mine
                    .map(
                      (promo) => PromotionCard(
                        promotion: promo,
                        currentUserId: uid,
                        showStatusBadge: true,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PromotionDetailsScreen(
                                promotionId: promo.id,
                                currentUserId: uid,
                              ),
                            ),
                          );
                        },
                        onToggleLike: () => _promotionService.toggleLike(
                          promotionId: promo.id,
                          uid: uid,
                          currentlyLiked: promo.isLikedBy(uid),
                        ),
                        onToggleSave: () => _promotionService.toggleSave(
                          promotionId: promo.id,
                          uid: uid,
                          currentlySaved: promo.isSavedBy(uid),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
