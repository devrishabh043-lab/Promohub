import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/app_user.dart';
import '../models/promotion.dart';
import '../services/promotion_service.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';

class AddPromotionScreen extends StatefulWidget {
  final User firebaseUser;
  final AppUser? appUser;
  final VoidCallback onSubmitted;

  const AddPromotionScreen({
    super.key,
    required this.firebaseUser,
    required this.appUser,
    required this.onSubmitted,
  });

  @override
  State<AddPromotionScreen> createState() => _AddPromotionScreenState();
}

class _AddPromotionScreenState extends State<AddPromotionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _promotionService = PromotionService();
  final _picker = ImagePicker();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _linkController = TextEditingController();
  final _contactController = TextEditingController();

  String _selectedCategory = PromotionCategories.all.first;
  File? _selectedImage;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _contactController.text =
        widget.appUser?.contactInfo ?? widget.firebaseUser.email ?? '';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _linkController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() => _selectedImage = File(picked.path));
      }
    } catch (e) {
      if (!mounted) return;
      _showSnack('Failed to pick image: $e', isError: true);
    }
  }

  Future<void> _submitPromotion() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_selectedImage == null) {
      _showSnack('Please upload a cover image or logo for your promotion.', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final creatorName = widget.appUser?.name ??
          widget.firebaseUser.displayName ??
          'PROMOHUB Creator';
      final creatorEmail = widget.firebaseUser.email ?? '';

      await _promotionService.createPromotion(
        title: _titleController.text,
        description: _descriptionController.text,
        category: _selectedCategory,
        imageFile: _selectedImage!,
        linkUrl: _linkController.text,
        creatorId: widget.firebaseUser.uid,
        creatorName: creatorName,
        creatorEmail: creatorEmail,
        contactDetails: _contactController.text,
      );

      if (!mounted) return;
      _titleController.clear();
      _descriptionController.clear();
      _linkController.clear();
      setState(() {
        _selectedImage = null;
        _selectedCategory = PromotionCategories.all.first;
      });

      _showSnack(
        'Promotion submitted! It is now pending admin approval.',
      );
      widget.onSubmitted();
    } catch (e) {
      if (!mounted) return;
      _showSnack('Submission failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? AppColors.danger : AppColors.surfaceElevated,
        content: Text(message, style: const TextStyle(color: Colors.white)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Create Promotion',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GestureDetector(
                onTap: _isSubmitting ? null : _pickImage,
                child: Container(
                  height: 190,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: _selectedImage != null
                          ? AppColors.primaryPurple
                          : AppColors.border,
                      width: 1.5,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _selectedImage != null
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.file(_selectedImage!, fit: BoxFit.cover),
                            Positioned(
                              bottom: 10,
                              right: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.background.withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.edit, size: 15),
                                    SizedBox(width: 6),
                                    Text(
                                      'Change Image',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 44,
                              color: AppColors.vibrantPurple,
                            ),
                            SizedBox(height: 10),
                            Text(
                              'Tap to Upload Promotion Image / Logo',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Recommended: 16:9 banner or square logo (max 5 MB)',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _titleController,
                validator: Validators.validateTitle,
                decoration: const InputDecoration(
                  labelText: 'Promotion Title',
                  hintText: 'e.g., TechVerse — Weekly AI & Coding Reviews',
                  prefixIcon: Icon(Icons.title_rounded),
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                dropdownColor: AppColors.surfaceElevated,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: PromotionCategories.all
                    .map(
                      (cat) => DropdownMenuItem(
                        value: cat,
                        child: Text(cat),
                      ),
                    )
                    .toList(),
                onChanged: _isSubmitting
                    ? null
                    : (val) {
                        if (val != null) setState(() => _selectedCategory = val);
                      },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _linkController,
                keyboardType: TextInputType.url,
                validator: Validators.validateUrl,
                decoration: const InputDecoration(
                  labelText: 'Website or YouTube Link',
                  hintText: 'https://youtube.com/@yourchannel',
                  prefixIcon: Icon(Icons.link_rounded),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _contactController,
                validator: Validators.validateContact,
                decoration: const InputDecoration(
                  labelText: 'Contact Promoter Email / Handle',
                  hintText: 'business@yourbrand.com or @handle',
                  prefixIcon: Icon(Icons.contact_mail_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                validator: Validators.validateDescription,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText:
                      'Describe your channel, brand, logo design service, or business...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primaryPurple.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primaryPurple.withValues(alpha: 0.35),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      color: AppColors.vibrantPurple,
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'All submissions go through our admin approval system before becoming publicly visible.',
                        style: TextStyle(fontSize: 12, color: Colors.white70),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submitPromotion,
                child: _isSubmitting
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text('SUBMIT FOR APPROVAL'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
