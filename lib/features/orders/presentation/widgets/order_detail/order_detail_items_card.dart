import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:toukh_provider/features/orders/presentation/widgets/order_detail/order_detail_section_title.dart';
import 'package:toukh_provider/core/utils/egp_label.dart';
import 'package:toukh_provider/l10n/app_strings.dart';
import 'package:toukh_ui/toukh_ui.dart';

/// Order ticket: line items + fee breakdown (primary focus for the partner).
class OrderDetailItemsCard extends StatelessWidget {
  const OrderDetailItemsCard({super.key, required this.row});

  final ProviderMasterOrderRow row;

  @override
  Widget build(BuildContext context) {
    final slice = row.slice;
    final serviceFee = slice.serviceFeeEgp > 0
        ? slice.serviceFeeEgp
        : OrderFeeBreakdownData.prorateServiceFee(
            masterServiceFeeEgp: row.master.serviceFeeEgp,
            masterSubtotalEgp: row.master.subtotalEgp,
            sliceOrderPriceEgp: slice.orderPriceEgp,
          );
    final delivery = slice.deliveryFeeEgp;
    final total = slice.orderPriceEgp + delivery + serviceFee;
    final items = slice.items.map(OrderItemCardData.fromSliceLine).toList();
    final storeLabel = row.master.providerOrderRefs
            .where((r) => r.providerId == slice.providerId)
            .map((r) => r.providerName?.trim())
            .whereType<String>()
            .where((n) => n.isNotEmpty)
            .firstOrNull ??
        AppStrings.Orders.detailSectionItems.tr;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OrderDetailSectionTitle(
          label: AppStrings.Orders.detailSectionItems.tr,
          icon: PhosphorIconsRegular.forkKnife,
        ),
        const SizedBox(height: AppSizes.spaceMd),
        OrderVendorItemsBlock(
          groups: [
            OrderVendorGroupData(
              providerId: slice.providerId,
              providerName: storeLabel,
              brandImageUrl: slice.providerBrandImageUrl,
              items: items,
              subtotalEgp: slice.orderPriceEgp,
            ),
          ],
          fees: OrderFeeBreakdownData(
            itemsSubtotalEgp: slice.orderPriceEgp,
            serviceFeeEgp: serviceFee,
            deliveryFeeEgp: delivery,
            totalEgp: total,
          ),
          itemsSubtotalLabel: AppStrings.Orders.detailItemsTotal.tr,
          deliveryLabel: AppStrings.Orders.detailDeliveryFee.tr,
          serviceLabel: AppStrings.Orders.detailServiceFee.tr,
          totalLabel: AppStrings.Orders.detailOrderTotal.tr,
          onServiceInfoTap: () {
            AppSnack.show(
              context,
              message: AppStrings.Orders.detailServiceFeeInfo.tr,
              state: AppSnackState.alert,
            );
          },
        ),
        if (_paymentMethodLabel(row.master.paymentMethod) case final method?) ...[
          const SizedBox(height: AppSizes.spaceSm),
          _PaymentMethodRow(method: method),
        ],
        // Own delivery with a delivery discount: the customer pays less.
        // Havit credits the rest to the store's wallet on delivery, unless
        // the admin set the discount on the deliverer.
        if (slice.fulfillmentMode == FulfillmentMode.store &&
            slice.deliveryDiscountEgp > 0) ...[
          const SizedBox(height: AppSizes.spaceSm),
          CustomText(
            slice.deliveryDiscountFundedByCourier
                ? AppStrings.Orders.detailOwnDeliveryDiscount.trParams({
                    'collect': egpLabel(delivery.toStringAsFixed(0)),
                    'off': egpLabel(slice.deliveryDiscountEgp.toStringAsFixed(0)),
                  })
                : AppStrings.Orders.detailHavitDeliveryDiscount.trParams({
                    'collect': egpLabel(delivery.toStringAsFixed(0)),
                    'bonus': egpLabel(slice.deliveryDiscountEgp.toStringAsFixed(0)),
                  }),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
        if (slice.fulfillmentMode == FulfillmentMode.courier) ...[
          const SizedBox(height: AppSizes.spaceSm),
          CustomText(
            AppStrings.Orders.detailCourierFeeHint.tr,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
                ),
          ),
          if (row.master.route?.zone case final zone?)
            CustomText(
              (zone.leftZone
                      ? AppStrings.Orders.detailZoneOutside
                      : AppStrings.Orders.detailZoneInside)
                  .trParams({
                'zone': zone.zoneName,
                'km': zone.outsideKm.toStringAsFixed(1),
              }),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
                  ),
            ),
        ],
      ],
    );
  }
}

/// Payment method as the customer chose it, in the app language.
String? _paymentMethodLabel(String? raw) {
  final m = raw?.trim().toLowerCase() ?? '';
  if (m.isEmpty) return null;
  return switch (m) {
    'cash' => AppStrings.Orders.payCash.tr,
    'prepaid' => AppStrings.Orders.payPrepaid.tr,
    'wallet' || 'havitpay' => AppStrings.Orders.payHavitWallet.tr,
    'wallets' => AppStrings.Orders.payMobileWallet.tr,
    'card' => AppStrings.Orders.payCard.tr,
    _ => raw!.trim(),
  };
}

class _PaymentMethodRow extends StatelessWidget {
  const _PaymentMethodRow({required this.method});

  final String method;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.spaceMd,
        vertical: AppSizes.spaceSm,
      ),
      decoration: BoxDecoration(
        color: AppColors.appColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      ),
      child: Row(
        children: [
          Icon(Icons.payments_outlined, size: 20, color: AppColors.appColor),
          const SizedBox(width: AppSizes.spaceSm),
          Expanded(
            child: CustomText(
              AppStrings.Orders.detailPaymentMethod.tr,
              style: t.bodyMedium,
            ),
          ),
          CustomText(
            method,
            style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
