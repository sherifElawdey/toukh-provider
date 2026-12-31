import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:toukh_provider/core/constants/app_constants.dart';
import 'package:toukh_provider/domain/entities/provider_profile.dart';
import 'package:toukh_provider/domain/repositories/provider_profile_repository.dart';
import 'package:toukh_ui/toukh_ui.dart';

class FirestoreProviderProfileRepository implements ProviderProfileRepository {
  FirestoreProviderProfileRepository(this._firestore, this._functions);

  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  CollectionReference<Map<String, dynamic>> get _providers =>
      _firestore.collection(AppConstants.providersCollection);

  @override
  Future<ProviderProfile?> getProfile(String uid) async {
    final snap = await _providers.doc(uid).get();
    if (!snap.exists) return null;
    final data = snap.data();
    if (data == null) return null;
    return ProviderProfile.fromFirestore(uid, data);
  }

  @override
  Stream<ProviderProfile?> watchProfile(String uid) {
    // An offline cache miss is "unknown", not "this account has no document".
    return _providers
        .doc(uid)
        .snapshots()
        .where((snap) => snap.exists || !snap.metadata.isFromCache)
        .map((snap) {
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      return ProviderProfile.fromFirestore(uid, data);
    });
  }

  @override
  Future<void> completeVerification() async {
    await _functions
        .httpsCallable('completeAccountVerification')
        .call<Object?>({'role': 'provider'});
  }

  @override
  Future<void> upsertProfile(ProviderProfile profile) async {
    await _providers.doc(profile.uid).set(
          profile.toFirestore(),
          SetOptions(merge: true),
        );
  }

  @override
  Future<void> setEmergencyClosed(
    String uid, {
    required bool closed,
    DateTime? until,
  }) async {
    final ref = _providers.doc(uid);
    // A transaction needs the server, unlike a plain update.
    await _firestore.runTransaction((tx) async {
      await tx.get(ref);
      tx.update(ref, {
        toukhEmergencyClosureField: closed
            ? {
                'closedAt': FieldValue.serverTimestamp(),
                'until': until == null ? null : Timestamp.fromDate(until),
                'reminderPending': true,
              }
            : FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }, timeout: const Duration(seconds: 15));
  }

  @override
  Future<bool> existsByPhone(String phoneDigits) async {
    final q = await _providers
        .where('phone', isEqualTo: phoneDigits)
        .limit(1)
        .get();
    return q.docs.isNotEmpty;
  }

  @override
  Future<void> addFcmToken({required String uid, required String token}) async {
    if (token.isEmpty) return;
    final ref = _providers.doc(uid);
    final snap = await ref.get();
    if (!snap.exists) return;
    final existing =
        (snap.data()?['fcmTokens'] as List<dynamic>?)?.cast<String>() ?? [];
    if (existing.contains(token)) return;
    final merged = ToukhFcmTokenSync.mergeFcmToken(existing, token);
    await ref.update({
      'fcmTokens': merged,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
