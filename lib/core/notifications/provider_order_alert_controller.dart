import 'package:flutter/foundation.dart';
import 'package:toukh_ui/toukh_ui.dart';

/// Holds the active foreground new-order alert for the provider shell.
class ProviderOrderAlertController extends ChangeNotifier {
  ProviderOrderAlertController._();
  static final ProviderOrderAlertController instance =
      ProviderOrderAlertController._();

  ToukhNotification? _active;
  final Set<String> _shownOrderIds = {};

  ToukhNotification? get active => _active;

  @visibleForTesting
  bool repeatUntilHandled = kIsWeb;

  void show(ToukhNotification notification, {bool playSound = true}) {
    final orderId = notification.orderId ??
        notification.payload['orderId']?.toString() ??
        '';
    if (orderId.isNotEmpty) {
      if (!_shownOrderIds.add(orderId)) {
        // The server repeats the push while the order waits: keep ringing,
        // unless the partner already closed the alert.
        if (_active?.orderId == orderId) _ring(notification, playSound: false);
        return;
      }
    }

    _active = notification;
    notifyListeners();
    _ring(notification, playSound: playSound);
  }

  /// Web: a long tone until the alert is opened, declined or closed. Phones
  /// ring through their own notifications, so one sound is enough there.
  void _ring(ToukhNotification notification, {required bool playSound}) {
    if (!ToukhPushConfig.isOrderAlertType(notification.type)) return;
    if (repeatUntilHandled) {
      ToukhNotifySound.startAlarm();
    } else if (playSound) {
      ToukhNotifySound.playOrderAlert();
    }
  }

  /// Hides the alert when it is about [id] (the order or request the
  /// partner just opened).
  void dismissFor(String? id) {
    final active = _active;
    final key = id?.trim() ?? '';
    if (active == null || key.isEmpty) return;
    final about = <String?>[
      active.orderId,
      active.payload['orderId']?.toString(),
      active.payload['requestId']?.toString(),
      active.payload['masterOrderId']?.toString(),
    ];
    if (about.any((v) => v?.trim() == key)) dismiss();
  }

  void dismiss() {
    if (_active == null) return;
    _active = null;
    if (repeatUntilHandled) ToukhNotifySound.stopAlarm();
    notifyListeners();
  }
}
