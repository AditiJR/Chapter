import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../model/app_user.dart';
import '../../model/user_profile.dart';

abstract class UserRepository {
  /// Creates the profile document if it does not exist yet.
  Future<void> ensureProfile(AppUser user);

  /// Writes the profile for a brand-new account, overwriting any default.
  Future<void> createProfile(AppUser user);

  Future<UserProfile?> getProfile(String uid);
  Stream<UserProfile?> watchProfile(String uid);
  Future<void> updateProfile(UserProfile profile);

  /// Sets the display photo (a small JPEG), or removes it when [bytes] is null.
  Future<void> setPhoto(String uid, Uint8List? bytes);

  /// Turns Chapter Premium on or off for [uid] (no real payment yet).
  Future<void> setPremium(String uid, bool premium);

  /// Records this device's FCM installation ID so the push function can reach it.
  Future<void> saveDevice(String uid, String installationId);
  Future<void> removeDevice(String uid, String installationId);

  /// Every other user, for picking someone to message.
  Future<List<UserProfile>> listUsers({required String excludeUid});
}

class FirestoreUserRepository extends UserRepository {
  FirestoreUserRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection('users').doc(uid);

  @override
  Future<void> ensureProfile(AppUser user) async {
    final ref = _doc(user.uid);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) tx.set(ref, UserProfile.fromUser(user).toMap());
    });
  }

  @override
  Future<void> createProfile(AppUser user) =>
      _doc(user.uid).set(UserProfile.fromUser(user).toMap());

  @override
  Future<UserProfile?> getProfile(String uid) async {
    final snap = await _doc(uid).get();
    final data = snap.data();
    return data == null ? null : UserProfile.fromMap(uid, data);
  }

  @override
  Stream<UserProfile?> watchProfile(String uid) =>
      _doc(uid).snapshots().map((snap) {
        final data = snap.data();
        return data == null ? null : UserProfile.fromMap(uid, data);
      });

  @override
  Future<void> updateProfile(UserProfile profile) =>
      _doc(profile.uid).set(profile.toMap(), SetOptions(merge: true));

  @override
  Future<void> setPhoto(String uid, Uint8List? bytes) => _doc(uid).set({
    'photo': bytes == null ? FieldValue.delete() : Blob(bytes),
  }, SetOptions(merge: true));

  @override
  Future<void> setPremium(String uid, bool premium) =>
      _doc(uid).set({'isPremium': premium}, SetOptions(merge: true));

  @override
  Future<void> saveDevice(String uid, String installationId) => _doc(uid)
      .collection('devices')
      .doc(installationId)
      .set({
        'platform': defaultTargetPlatform.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> removeDevice(String uid, String installationId) =>
      _doc(uid).collection('devices').doc(installationId).delete();

  @override
  Future<List<UserProfile>> listUsers({required String excludeUid}) async {
    final snap = await _db.collection('users').get();
    final users = [
      for (final d in snap.docs)
        if (d.id != excludeUid) UserProfile.fromMap(d.id, d.data()),
    ];
    users.sort(
      (a, b) =>
          a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
    );
    return users;
  }
}
