import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/app_user.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<void> register({
    required String name,
    required String email,
    required String password,
    String contactInfo = '',
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-null',
        message: 'Failed to create user session.',
      );
    }

    await user.updateDisplayName(name.trim());

    final profile = AppUser(
      uid: user.uid,
      name: name.trim(),
      email: email.trim(),
      bio: 'Creator & Promoter on PROMOHUB',
      contactInfo: contactInfo.trim().isEmpty ? email.trim() : contactInfo.trim(),
      role: 'user',
      createdAt: DateTime.now(),
    );

    await _firestore.collection('users').doc(user.uid).set(profile.toMap());
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Stream<AppUser?> streamUserProfile(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return AppUser.fromFirestore(doc);
    });
  }

  Future<void> updateUserProfile({
    required String uid,
    required String name,
    required String bio,
    required String contactInfo,
  }) async {
    await _auth.currentUser?.updateDisplayName(name.trim());
    await _firestore.collection('users').doc(uid).update({
      'name': name.trim(),
      'bio': bio.trim(),
      'contactInfo': contactInfo.trim(),
    });
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}
