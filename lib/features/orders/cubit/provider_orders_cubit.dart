import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:toukh_provider/core/firebase/app_firebase_errors.dart';
import 'package:get/get.dart';
import 'package:toukh_provider/core/notifications/provider_order_alert_controller.dart';
import 'package:toukh_provider/core/notifications/push_bootstrap.dart';
import 'package:toukh_provider/core/router/app_routes.dart';
import 'package:toukh_provider/di/service_locator.dart';
import 'package:toukh_provider/domain/repositories/provider_orders_repository.dart';
import 'package:toukh_provider/domain/services/order_qr_service.dart';
import 'package:toukh_provider/features/auth/cubit/auth_cubit.dart';
import 'package:toukh_provider/features/orders/cubit/provider_orders_state.dart';
import 'package:toukh_provider/features/shop_requests/presentation/shop_requests_screen.dart';
import 'package:toukh_provider/l10n/app_strings.dart';
import 'package:toukh_ui/toukh_ui.dart';

export 'provider_orders_state.dart' show ProviderOrdersState;

class ProviderOrdersCubit extends Cubit<ProviderOrdersState> {
  ProviderOrdersCubit({
    required AuthCubit authCubit,
    required ProviderOrdersRepository ordersRepository,
  })  : _authCubit = authCubit,
        _ordersRepository = ordersRepository,
        super(const ProviderOrdersState());

  final AuthCubit _authCubit;
  final ProviderOrdersRepository _ordersRepository;

  StreamSubscription<List<MasterOrder>>? _ordersSub;
  String? _boundUid;
  final Set<String> _alertedIncomingOrderIds = {};
  bool _ordersStreamPrimed = false;

  /// Open special requests: a new one alerts in-app like a new order.
  StreamSubscription<List<ShopRequest>>? _shopRequestsSub;
  final Set<String> _alertedShopRequestIds = {};
  bool _shopRequestsPrimed = false;

  void start() {
    _authCubit.stream.listen(_onAuth);
    _onAuth(_authCubit.state);
  }

  void _onAuth(AuthState auth) {
    if (auth is! Authenticated) {
      _boundUid = null;
      _alertedIncomingOrderIds.clear();
      _ordersStreamPrimed = false;
      _ordersSub?.cancel();
      _ordersSub = null;
      _cancelShopRequests();
      emit(const ProviderOrdersState(loading: false, orders: []));
      return;
    }

    final uid = auth.user.uid;
    if (_boundUid == uid) return;
    _subscribe(uid);
  }

  bool get _takesSpecialRequests {
    final auth = _authCubit.state;
    return auth is Authenticated && auth.profile.takesSpecialRequests;
  }

  /// Re-subscribe to orders and clear any error banner.
  void refresh() {
    final auth = _authCubit.state;
    if (auth is! Authenticated) return;
    _subscribe(auth.user.uid);
  }

  void _subscribe(String uid) {
    _boundUid = uid;
    _ordersSub?.cancel();
    _alertedIncomingOrderIds.clear();
    _ordersStreamPrimed = false;
    emit(state.copyWith(loading: true, providerUid: uid, clearError: true));

    _ordersSub = _ordersRepository.watchOrders(uid).listen(
      (orders) {
        _maybeShowIncomingOrderAlerts(uid, orders);
        emit(state.copyWith(loading: false, orders: orders, clearError: true));
      },
      onError: (Object e) {
        emit(state.copyWith(
          loading: false,
          errorMessage: appFirebaseError(e),
        ));
      },
    );
    _subscribeShopRequests(uid);
  }

  void _cancelShopRequests() {
    _shopRequestsSub?.cancel();
    _shopRequestsSub = null;
    _alertedShopRequestIds.clear();
    _shopRequestsPrimed = false;
  }

  void _subscribeShopRequests(String uid) {
    _cancelShopRequests();
    if (!_takesSpecialRequests) return;
    _shopRequestsSub = watchProviderShopRequests(uid).listen(
      _maybeShowIncomingShopRequestAlerts,
      // The push still alerts; this is only the in-app fallback.
      onError: (Object _) {},
    );
  }

  /// Same in-app alert as a new order when a special request arrives (the
  /// push may be late, or the app may have no push permission).
  void _maybeShowIncomingShopRequestAlerts(List<ShopRequest> requests) {
    final pending = requests.where((r) => r.status == ShopRequestStatus.pending);
    final pendingIds = {for (final r in pending) r.id};
    for (final id in _alertedShopRequestIds) {
      if (!pendingIds.contains(id)) {
        ProviderOrderAlertController.instance.dismissFor(id);
      }
    }
    if (!_shopRequestsPrimed) {
      _shopRequestsPrimed = true;
      _alertedShopRequestIds.addAll(pending.map((r) => r.id));
      return;
    }
    for (final r in pending) {
      if (!_alertedShopRequestIds.add(r.id)) continue;
      final name = r.customerName?.trim() ?? '';
      ProviderOrderAlertController.instance.show(
        ToukhNotification(
          id: 'shop_request_${r.id}',
          title: name.isEmpty
              ? AppStrings.ShopRequests.kindLabel.tr
              : AppStrings.ShopRequests.alertTitle.trParams({'name': name}),
          description: r.items.length > 1
              ? r.items.take(3).map((i) => '• ${i.text}').join('\n')
              : (r.text.isEmpty ? AppStrings.ShopRequests.photoOnly.tr : r.text),
          imageUrl: r.imageUrl,
          rootRoute: AppRoutes.orders,
          type: shopRequestNewType,
          // Same key the push carries, so one request alerts once.
          orderId: r.id,
          payload: {'requestId': r.id, 'kind': 'shop_request'},
        ),
      );
    }
  }

  void setSort(ProviderOrdersSort sort) {
    emit(state.copyWith(sort: sort));
  }

  void setWithCourierOnly(bool value) {
    emit(state.copyWith(withCourierOnly: value));
  }

  Future<void> approve(String orderId) async {
    final auth = _authCubit.state;
    if (auth is! Authenticated) return;
    if (_findRow(orderId) == null) return;

    final config = auth.profile.deliveryConfig;
    final selfManaged = config?.manageFromAccount ?? false;
    final storeDelivers = selfManaged || (config?.offersDelivery ?? false);
    await _runAction(orderId, () => _ordersRepository.approveOrder(
          providerId: auth.user.uid,
          orderId: orderId,
          storeDelivers: storeDelivers,
          selfManagedDelivery: selfManaged,
        ));
  }

  Future<void> cancel(String orderId) async {
    final auth = _authCubit.state;
    if (auth is! Authenticated) return;
    await _runAction(orderId, () => _ordersRepository.cancelOrder(
          providerId: auth.user.uid,
          orderId: orderId,
        ));
  }

  Future<void> approvePharmacyRequest({
    required String orderId,
    required String pharmacistNote,
    required List<String> approvedItemIds,
    required double quotedSubtotalEgp,
    required double quotedDeliveryFeeEgp,
  }) async {
    final auth = _authCubit.state;
    if (auth is! Authenticated) return;
    await _runAction(
      orderId,
      () => _ordersRepository.approvePharmacyRequest(
        providerId: auth.user.uid,
        masterOrderId: orderId,
        pharmacistNote: pharmacistNote,
        approvedItemIds: approvedItemIds,
        quotedSubtotalEgp: quotedSubtotalEgp,
        quotedDeliveryFeeEgp: quotedDeliveryFeeEgp,
      ),
    );
  }

  Future<String?> requestDelivery({
    required String orderId,
    required Location searchCenter,
  }) async {
    final auth = _authCubit.state;
    if (auth is! Authenticated) return null;
    try {
      emit(state.copyWith(actionInFlightId: orderId));
      final requestId = await _ordersRepository.requestDelivery(
        providerId: auth.user.uid,
        orderId: orderId,
        searchCenter: searchCenter,
      );
      emit(state.copyWith(clearActionInFlight: true));
      return requestId;
    } catch (e) {
      emit(state.copyWith(
        clearActionInFlight: true,
        errorMessage: appFirebaseError(e),
      ));
      return null;
    }
  }

  Future<void> markReadyForPickup(String orderId) async {
    final auth = _authCubit.state;
    if (auth is! Authenticated) return;
    await _runAction(orderId, () => _ordersRepository.markReadyForPickup(
          providerId: auth.user.uid,
          orderId: orderId,
        ));
  }

  Future<void> markStoreOutForDelivery(String orderId) async {
    final auth = _authCubit.state;
    if (auth is! Authenticated) return;
    await _runAction(orderId, () => _ordersRepository.markStoreOutForDelivery(
          providerId: auth.user.uid,
          orderId: orderId,
        ));
  }

  Future<void> assignStoreDriverAndDispatch({
    required String orderId,
    required String driverId,
    required String driverName,
    String? driverPhotoUrl,
  }) async {
    final auth = _authCubit.state;
    if (auth is! Authenticated) return;
    await _runAction(
      orderId,
      () => _ordersRepository.assignStoreDriverAndDispatch(
        providerId: auth.user.uid,
        orderId: orderId,
        driverId: driverId,
        driverName: driverName,
        driverPhotoUrl: driverPhotoUrl,
      ),
    );
  }

  Future<void> confirmHandoff(String orderId) async {
    final auth = _authCubit.state;
    if (auth is! Authenticated) return;
    await _runAction(orderId, () => _ordersRepository.confirmHandoffToCourier(
          providerId: auth.user.uid,
          orderId: orderId,
        ));
  }

  Future<void> markDelivered(String orderId, {required String completionCode}) async {
    final auth = _authCubit.state;
    if (auth is! Authenticated) return;
    await _runAction(orderId, () => _ordersRepository.markDelivered(
          providerId: auth.user.uid,
          orderId: orderId,
          completionCode: completionCode,
        ));
  }

  Future<void> markDeliveredViaQr(String qrPayload) async {
    await _runAction('qr', () => getIt<OrderQrService>().verifyDeliveryQr(qrPayload));
  }

  ProviderMasterOrderRow? orderById(String id) => _findRow(id);

  ProviderMasterOrderRow? _findRow(String id) {
    final uid = state.providerUid;
    if (uid == null) return null;
    for (final m in state.orders) {
      if (m.id == id && m.hasProviderSlice(uid)) {
        return ProviderMasterOrderRow.fromMaster(m, uid);
      }
    }
    return null;
  }

  Future<void> _runAction(String orderId, Future<void> Function() fn) async {
    try {
      emit(state.copyWith(actionInFlightId: orderId, clearError: true));
      await fn();
      emit(state.copyWith(clearActionInFlight: true));
    } catch (e) {
      emit(state.copyWith(
        clearActionInFlight: true,
        errorMessage: appFirebaseError(e),
      ));
    }
  }

  void _maybeShowIncomingOrderAlerts(String providerId, List<MasterOrder> orders) {
    if (!_ordersStreamPrimed) {
      _ordersStreamPrimed = true;
      for (final master in orders) {
        if (!master.hasProviderSlice(providerId)) continue;
        if (master.globalStatus.isTerminal) continue;
        final slice = master.sliceFor(providerId);
        if (slice != null && slice.isIncoming) {
          _alertedIncomingOrderIds.add(master.id);
        }
      }
      return;
    }

    final waiting = <String>{};
    for (final master in orders) {
      if (!master.hasProviderSlice(providerId)) continue;
      if (master.globalStatus.isTerminal) continue;
      final slice = master.sliceFor(providerId);
      if (slice == null || !slice.isIncoming) continue;
      waiting.add(master.id);
      if (_alertedIncomingOrderIds.contains(master.id)) continue;
      _alertedIncomingOrderIds.add(master.id);

      final notification = ToukhOrderNotificationTemplates.notificationFromProviderOrder(
        notificationId: master.id,
        order: _sliceToNotificationMap(master, slice),
        providerId: providerId,
        orderId: master.id,
      );
      ProviderOrderAlertController.instance.show(notification);
    }
    // Accepted or cancelled meanwhile, maybe on another device: stop alerting.
    for (final id in _alertedIncomingOrderIds) {
      if (!waiting.contains(id)) {
        ProviderOrderAlertController.instance.dismissFor(id);
      }
    }
  }

  Map<String, dynamic> _sliceToNotificationMap(
    MasterOrder master,
    ProviderOrderSlice slice,
  ) {
    final map = <String, dynamic>{
      'customerId': slice.customerId,
      'masterOrderId': master.id,
      'orderPrice': slice.orderPriceEgp,
      'deliveryPrice': slice.deliveryFeeEgp,
      'totalEgp': slice.totalEgp,
      'items': [
        for (final item in slice.items)
          {
            'title': item.name,
            'quantity': item.quantity,
            'lineTotalEgp': item.lineTotalEgp,
          },
      ],
    };
    if (providerCanViewCustomerContact(master, slice)) {
      final name = slice.customerName ?? master.customerName;
      if (name != null && name.trim().isNotEmpty) {
        map['customerName'] = name;
      }
    }
    return map;
  }

  @override
  Future<void> close() {
    _ordersSub?.cancel();
    _shopRequestsSub?.cancel();
    return super.close();
  }
}
