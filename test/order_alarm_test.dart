import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toukh_provider/core/notifications/provider_order_alert_controller.dart';
import 'package:toukh_ui/toukh_ui.dart';

ToukhNotification _order(String id, {String type = 'order_placed'}) =>
    ToukhNotification(
      id: 'n_$id',
      title: 'طلب جديد',
      description: '',
      rootRoute: '/orders/$id',
      type: type,
      orderId: id,
      payload: {'orderId': id},
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final c = ProviderOrderAlertController.instance;

  setUp(() {
    // No audio plugin in tests.
    for (final name in ['xyz.luan/audioplayers', 'xyz.luan/audioplayers.global']) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(name), (_) async => null);
    }
    c.repeatUntilHandled = true;
  });
  tearDown(() {
    c.dismiss();
    ToukhNotifySound.stopAlarm();
  });

  testWidgets('on the web a new order rings until it is handled',
      (tester) async {
    c.show(_order('o1'), playSound: false);
    expect(ToukhNotifySound.isAlarmOn, isTrue);
    await tester.pump(const Duration(seconds: 30));
    expect(ToukhNotifySound.isAlarmOn, isTrue);
    // A hidden-tab ring, which ends once the page is seen, can't replace it.
    ToukhNotifySound.ringUntilSeen();
    await tester.pump(const Duration(seconds: 10));
    expect(ToukhNotifySound.isAlarmOn, isTrue);
    c.dismissFor('o1');
    expect(ToukhNotifySound.isAlarmOn, isFalse);
  });

  test('a repeated push rings again only while the alert is open', () {
    c.show(_order('o2'), playSound: false);
    ToukhNotifySound.stopAlarm();
    c.show(_order('o2'), playSound: false);
    expect(ToukhNotifySound.isAlarmOn, isTrue);
    c.dismiss();
    c.show(_order('o2'), playSound: false);
    expect(ToukhNotifySound.isAlarmOn, isFalse);
  });

  test('other notifications and phones do not start the alarm', () {
    c.show(_order('o3', type: 'courier_late'), playSound: false);
    expect(ToukhNotifySound.isAlarmOn, isFalse);
    c.repeatUntilHandled = false;
    c.show(_order('o4'), playSound: false);
    expect(ToukhNotifySound.isAlarmOn, isFalse);
  });
}
