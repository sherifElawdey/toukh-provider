import 'package:toukh_provider/domain/entities/provider_profile.dart';

abstract class ProviderProfileRepository {
  Future<ProviderProfile?> getProfile(String uid);

  Stream<ProviderProfile?> watchProfile(String uid);

  Future<void> upsertProfile(ProviderProfile profile);

  /// Closes the store now, until [until] (null: until it reopens), or
  /// reopens it. Fails when offline, so the switch never shows a state
  /// customers don't see.
  Future<void> setEmergencyClosed(
    String uid, {
    required bool closed,
    DateTime? until,
  });

  /// Returns true if any document in [providers] has this national/E.164 digit string.
  Future<bool> existsByPhone(String phoneDigits);

  Future<void> addFcmToken({required String uid, required String token});

  /// Sign-up is finished (phone verified, menu or portfolio done). The server
  /// activates the account right away when admin review is turned off.
  Future<void> completeVerification();
}
