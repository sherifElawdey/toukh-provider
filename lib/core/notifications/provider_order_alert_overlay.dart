import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:toukh_provider/core/firebase/app_firebase_errors.dart';
import 'package:toukh_provider/core/notifications/notification_navigation.dart';
import 'package:toukh_provider/core/notifications/provider_order_alert_controller.dart';
import 'package:toukh_provider/core/notifications/push_bootstrap.dart';
import 'package:toukh_provider/di/service_locator.dart';
import 'package:toukh_provider/features/home_service_requests/cubit/provider_home_service_requests_cubit.dart';
import 'package:toukh_provider/features/orders/cubit/provider_orders_cubit.dart';
import 'package:toukh_provider/l10n/app_strings.dart';
import 'package:toukh_ui/toukh_ui.dart';
import 'package:toukh_provider/core/utils/egp_label.dart';

/// Persistent top banner for new orders while the provider app is in the foreground.
class ProviderOrderAlertOverlay extends StatelessWidget {
  const ProviderOrderAlertOverlay({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ProviderOrderAlertController.instance,
      builder: (context, _) {
        final alert = ProviderOrderAlertController.instance.active;
        return Stack(
          children: [
            child,
            if (alert != null)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _OrderAlertBanner(
                  key: ValueKey(alert.id),
                  notification: alert,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _OrderAlertBanner extends StatefulWidget {
  const _OrderAlertBanner({super.key, required this.notification});

  final ToukhNotification notification;

  @override
  State<_OrderAlertBanner> createState() => _OrderAlertBannerState();
}

class _OrderAlertBannerState extends State<_OrderAlertBanner> {
  bool _busy = false;

  ToukhNotification get notification => widget.notification;

  String get _orderId =>
      notification.orderId ?? notification.payload['orderId']?.toString() ?? '';

  String get _requestId => notification.payload['requestId']?.toString() ?? '';

  /// A customer's special request (a list to price), alerted like an order.
  bool get _isShopRequest =>
      notification.type == shopRequestNewType ||
      notification.payload['kind']?.toString() == 'shop_request';

  bool get _isHomeServiceRequest =>
      !_isShopRequest &&
      (notification.type ==
              ToukhHomeServiceNotificationTypes.homeServiceRequestPlaced ||
          _requestId.isNotEmpty);

  String _subtitle() {
    if (_isHomeServiceRequest || _isShopRequest) {
      return notification.description;
    }
    final payload = notification.payload;
    final items = payload['items'];
    if (items is List && items.isNotEmpty) {
      final lines = <String>[];
      for (final raw in items.take(3)) {
        if (raw is! Map) continue;
        final m = Map<String, dynamic>.from(raw);
        final name = m['name']?.toString() ?? AppStrings.Common.item.tr;
        final qty = m['quantity'] ?? 1;
        final total = m['lineTotalEgp'] ?? m['unitPrice'];
        lines.add('$qty× $name — ${total == null ? '' : egpLabel(total)}');
      }
      if (items.length > 3) {
        lines.add(
          AppStrings.Orders.alertMoreItems.trParams({
            'count': '${items.length - 3}',
          }),
        );
      }
      final total = payload['totalEgp'];
      if (total != null) {
        lines.add(
          AppStrings.Orders.alertTotal.trParams({'amount': egpLabel(total)}),
        );
      }
      return lines.join('\n');
    }
    return notification.description;
  }

  Future<void> _onShow() async {
    if (_busy) return;
    await handleProviderNotificationTap(notification);
    ProviderOrderAlertController.instance.dismiss();
  }

  Future<void> _onReject() async {
    if (_busy) return;
    if (_isShopRequest) return _declineShopRequest();
    final isHomeService = _isHomeServiceRequest;
    if (isHomeService) {
      if (_requestId.isEmpty) return;
    } else {
      if (_orderId.isEmpty) return;
    }

    setState(() => _busy = true);
    try {
      if (isHomeService) {
        await getIt<ProviderHomeServiceRequestsCubit>().decline(_requestId);
      } else {
        await getIt<ProviderOrdersCubit>().cancel(_orderId);
      }
      ProviderOrderAlertController.instance.dismiss();
    } catch (_) {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Declines the whole special request, as from its card on the Orders tab.
  Future<void> _declineShopRequest() async {
    if (_requestId.isEmpty) return;
    setState(() => _busy = true);
    try {
      await getIt<FirebaseFunctions>()
          .httpsCallable('respondShopRequest')
          .call<void>({'requestId': _requestId, 'action': 'decline', 'note': ''});
      ProviderOrderAlertController.instance.dismiss();
      if (mounted) {
        AppSnack.show(context, message: AppStrings.ShopRequests.declined.tr, state: AppSnackState.success);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      AppSnack.show(context, message: appFirebaseError(e), state: AppSnackState.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final orderId = _orderId;
    final requestId = _requestId;
    final isHomeService = _isHomeServiceRequest;
    final isShopRequest = _isShopRequest;
    final imageUrl = notification.imageUrl;
    final canAct = !_busy &&
        (isHomeService || isShopRequest ? requestId.isNotEmpty : orderId.isNotEmpty);

    return Material(
      elevation: 8,
      color: scheme.surface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (imageUrl != null && imageUrl.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: HavitNetworkImage(
                    imageUrl: imageUrl,
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                  ),
                )
              else
                _placeholderIcon(
                  scheme,
                  icon: isShopRequest
                      ? PhosphorIconsRegular.notePencil
                      : isHomeService
                          ? ToukhIcons.home
                          : ToukhIcons.orders,
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: canAct ? _onShow : null,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CustomText(
                              notification.title,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: AppSizes.fontLabel,
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            CustomText(
                              _subtitle(),
                              maxLines: 5,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.3,
                                color:
                                    scheme.onSurface.withValues(alpha: 0.75),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: canAct ? _onShow : null,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.appColor,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                            ),
                            child: CustomText(
                              AppStrings.Orders.seeDetails.tr,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: canAct ? _onReject : null,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.error,
                              side: const BorderSide(color: AppColors.error),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                            ),
                            child: _busy
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.error,
                                    ),
                                  )
                                : CustomText(
                                    AppStrings.Drivers.reject.tr,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: AppStrings.Orders.actionDismiss.tr,
                onPressed: _busy
                    ? null
                    : ProviderOrderAlertController.instance.dismiss,
                icon: Icon(ToukhIcons.close, color: scheme.onSurface),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholderIcon(ColorScheme scheme, {required IconData icon}) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.appColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        icon,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}
