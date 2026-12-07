import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/promotion.dart';
import '../models/promotion_report.dart';
import '../utils/validators.dart';

class PromotionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  CollectionReference<Map<String, dynamic>> get _promoRef =>
      _firestore.collection('promotions');

  CollectionReference<Map<String, dynamic>> get _reportRef =>
      _firestore.collection('reports');

  Stream<List<Promotion>> streamApprovedPromotions() {
    return _promoRef
        .where('status', isEqualTo: 'approved')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(Promotion.fromFirestore).toList());
  }

  Stream<List<Promotion>> streamUserPromotions(String uid) {
    return _promoRef
        .where('creatorId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(Promotion.fromFirestore).toList());
  }

  Stream<List<Promotion>> streamSavedPromotions(String uid) {
    return _promoRef
        .where('status', isEqualTo: 'approved')
        .where('savedBy', arrayContains: uid)
        .snapshots()
        .map((snap) => snap.docs.map(Promotion.fromFirestore).toList());
  }

  Stream<Promotion?> streamSinglePromotion(String promotionId) {
    return _promoRef.doc(promotionId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return Promotion.fromFirestore(doc);
    });
  }

  Future<String> uploadPromotionImage({
    required String uid,
    required File imageFile,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final ref = _storage.ref().child('promotion_images/$uid/$timestamp.jpg');
    final uploadTask = await ref.putFile(
      imageFile,
      SettableMetadata(contentType: 'image/jpeg'),
    );
    return uploadTask.ref.getDownloadURL();
  }

  Future<void> createPromotion({
    required String title,
    required String description,
    required String category,
    required File imageFile,
    required String linkUrl,
    required String creatorId,
    required String creatorName,
    required String creatorEmail,
    required String contactDetails,
  }) async {
    final imageUrl = await uploadPromotionImage(
      uid: creatorId,
      imageFile: imageFile,
    );

    await _promoRef.add({
      'title': title.trim(),
      'description': description.trim(),
      'category': category,
      'imageUrl': imageUrl,
      'linkUrl': Validators.normalizeUrl(linkUrl),
      'creatorId': creatorId,
      'creatorName': creatorName.trim(),
      'creatorEmail': creatorEmail.trim(),
      'contactDetails': contactDetails.trim(),
      'status': 'pending',
      'isFeatured': false,
      'likedBy': <String>[],
      'savedBy': <String>[],
      'reportCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> toggleLike({
    required String promotionId,
    required String uid,
    required bool currentlyLiked,
  }) async {
    await _promoRef.doc(promotionId).update({
      'likedBy': currentlyLiked
          ? FieldValue.arrayRemove([uid])
          : FieldValue.arrayUnion([uid]),
    });
  }

  Future<void> toggleSave({
    required String promotionId,
    required String uid,
    required bool currentlySaved,
  }) async {
    await _promoRef.doc(promotionId).update({
      'savedBy': currentlySaved
          ? FieldValue.arrayRemove([uid])
          : FieldValue.arrayUnion([uid]),
    });
  }

  Future<void> reportPromotion({
    required Promotion promotion,
    required String reporterId,
    required String reporterEmail,
    required String reason,
  }) async {
    final batch = _firestore.batch();
    final newReport = _reportRef.doc();
    batch.set(newReport, {
      'promotionId': promotion.id,
      'promotionTitle': promotion.title,
      'reporterId': reporterId,
      'reporterEmail': reporterEmail,
      'reason': reason.trim(),
      'resolved': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    batch.update(_promoRef.doc(promotion.id), {
      'reportCount': FieldValue.increment(1),
    });

    await batch.commit();
  }

  Stream<List<Promotion>> streamAllPromotionsForAdmin() {
    return _promoRef
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(Promotion.fromFirestore).toList());
  }

  Stream<List<PromotionReport>> streamReportsForAdmin() {
    return _reportRef
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(PromotionReport.fromFirestore).toList());
  }

  Future<void> updatePromotionStatus({
    required String promotionId,
    required PromotionStatus status,
  }) async {
    await _promoRef.doc(promotionId).update({
      'status': status.name,
    });
  }

  Future<void> toggleFeatured({
    required String promotionId,
    required bool isFeatured,
  }) async {
    await _promoRef.doc(promotionId).update({
      'isFeatured': isFeatured,
    });
  }

  Future<void> deletePromotion(String promotionId) async {
    await _promoRef.doc(promotionId).delete();
  }

  Future<void> resolveReport(String reportId) async {
    await _reportRef.doc(reportId).update({'resolved': true});
  }
}
