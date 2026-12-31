import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:toukh_provider/core/firebase/app_firebase_errors.dart';
import 'package:toukh_provider/core/notifications/provider_order_alert_controller.dart';
import 'package:toukh_provider/domain/entities/provider_home_service_request.dart';
import 'package:toukh_provider/domain/repositories/provider_home_service_requests_repository.dart';
import 'package:toukh_provider/features/auth/cubit/auth_cubit.dart';
import 'package:toukh_provider/features/home_service_requests/cubit/home_service_schedule_helpers.dart';
import 'package:toukh_provider/features/home_service_requests/cubit/provider_home_service_requests_state.dart';
import 'package:toukh_ui/toukh_ui.dart';

export 'provider_home_service_requests_state.dart';

class ProviderHomeServiceRequestsCubit
    extends Cubit<ProviderHomeServiceRequestsState> {
  ProviderHomeServiceRequestsCubit({
    required AuthCubit authCubit,
    required ProviderHomeServiceRequestsRepository requestsRepository,
  })  : _authCubit = authCubit,
        _requestsRepository = requestsRepository,
        super(const ProviderHomeServiceRequestsState());

  final AuthCubit _authCubit;
  final ProviderHomeServiceRequestsRepository _requestsRepository;

  StreamSubscription<List<ProviderHomeServiceRequest>>? _sub;
  String? _boundUid;
  bool _requestsStreamPrimed = false;
  final Set<String> _alertedIncomingRequestIds = {};

  void start() {
    _authCubit.stream.listen(_onAuth);
    _onAuth(_authCubit.state);
  }

  void _onAuth(AuthState auth) {
    if (auth is! Authenticated) {
      _boundUid = null;
      _sub?.cancel();
      _sub = null;
      _requestsStreamPrimed = false;
      _alertedIncomingRequestIds.clear();
      emit(const ProviderHomeServiceRequestsState(loading: false, requests: []));
      return;
    }

    final uid = auth.user.uid;
    if (_boundUid == uid) return;
    _subscribe(uid);
  }

  /// Re-subscribe to requests and clear any error banner.
  void refresh() {
    final auth = _authCubit.state;
    if (auth is! Authenticated) return;
    _subscribe(auth.user.uid);
  }

  void _subscribe(String uid) {
    _boundUid = uid;
    _sub?.cancel();
    _requestsStreamPrimed = false;
    emit(state.copyWith(loading: true, providerUid: uid, clearError: true));

    _sub = _requestsRepository.watchRequests(uid).listen(
      (requests) {
        _maybeShowIncomingRequestAlerts(uid, requests);
        emit(state.copyWith(
          loading: false,
          requests: requests,
          clearError: true,
        ));
      },
      onError: (Object e) {
        emit(state.copyWith(
          loading: false,
          errorMessage: appFirebaseError(e),
        ));
      },
    );
  }

  Future<void> submitQuote({
    required String requestId,
    required double quotedPriceEgp,
    required DateTime scheduledAt,
  }) async {
    final uid = state.providerUid;
    if (uid == null) return;
    await _requestsRepository.submitQuote(
      requestId: requestId,
      providerId: uid,
      quotedPriceEgp: quotedPriceEgp,
      scheduledAt: scheduledAt,
    );
  }

  Future<void> proposeDateChange({
    required String requestId,
    required DateTime proposedAt,
    required String reason,
  }) async {
    final uid = state.providerUid;
    if (uid == null) return;
    await _requestsRepository.proposeDateChange(
      requestId: requestId,
      providerId: uid,
      proposedAt: proposedAt,
      reason: reason,
    );
  }

  Future<void> decline(String requestId) async {
    final uid = state.providerUid;
    if (uid == null) return;
    await _requestsRepository.declineRequest(
      requestId: requestId,
      providerId: uid,
    );
  }

  Future<void> markOnMyWay(String requestId) async {
    final uid = state.providerUid;
    if (uid == null) return;
    await _requestsRepository.markOnMyWay(
      requestId: requestId,
      providerId: uid,
    );
  }

  Future<void> markCompleted(
    String requestId, {
    String? completionCode,
    String? qrPayload,
  }) async {
    final uid = state.providerUid;
    if (uid == null) return;
    await _requestsRepository.markCompleted(
      requestId: requestId,
      providerId: uid,
      completionCode: completionCode,
      qrPayload: qrPayload,
    );
  }

  ProviderHomeServiceRequest? requestById(String requestId) {
    for (final r in state.requests) {
      if (r.id == requestId) return r;
    }
    return null;
  }

  void setHistoryFilter(HomeServiceHistoryFilter filter) {
    if (state.historyFilter == filter) return;
    emit(state.copyWith(historyFilter: filter));
  }

  void _maybeShowIncomingRequestAlerts(
    String providerId,
    List<ProviderHomeServiceRequest> requests,
  ) {
    if (!_requestsStreamPrimed) {
      _requestsStreamPrimed = true;
      for (final request in requests) {
        if (request.isIncoming) {
          _alertedIncomingRequestIds.add(request.id);
        }
      }
      return;
    }

    for (final request in requests) {
      if (!request.isIncoming) continue;
      if (_alertedIncomingRequestIds.contains(request.id)) continue;
      _alertedIncomingRequestIds.add(request.id);

      final notification =
          ToukhHomeServiceNotificationTemplates.notificationFromProviderRequest(
        notificationId: request.id,
        request: _requestToNotificationMap(request),
        providerId: providerId,
        requestId: request.id,
      );
      ProviderOrderAlertController.instance.show(notification);
    }
    // Answered or cancelled meanwhile, maybe on another device.
    final waiting = {
      for (final request in requests)
        if (request.isIncoming) request.id,
    };
    for (final id in _alertedIncomingRequestIds) {
      if (!waiting.contains(id)) {
        ProviderOrderAlertController.instance.dismissFor(id);
      }
    }
  }

  Map<String, dynamic> _requestToNotificationMap(
    ProviderHomeServiceRequest request,
  ) {
    return {
      'userId': request.userId,
      'customerName': request.customerName,
      'categoryTitle': request.categoryTitle,
      'note': request.note,
      'status': request.status,
    };
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
