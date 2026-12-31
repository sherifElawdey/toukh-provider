import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:toukh_provider/features/orders/presentation/widgets/order_detail/order_detail_section_title.dart';
import 'package:toukh_provider/features/orders/presentation/widgets/order_detail/order_detail_surface_card.dart';
import 'package:toukh_provider/l10n/app_strings.dart';
import 'package:toukh_ui/toukh_ui.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' show LatLng;
import 'package:url_launcher/url_launcher.dart';

/// Shared client contact + address payload for order detail screens.
class ClientDetailsViewData {
  const ClientDetailsViewData({
    required this.name,
    this.photoUrl,
    this.phone,
    this.addressTitle,
    this.addressFormatted,
    this.lat = 0,
    this.lng = 0,
    this.canView = true,
    this.hiddenMessage,
    this.nameOnly = false,
    this.village,
    this.storeLat,
    this.storeLng,
  });

  final String name;
  final String? photoUrl;

  /// Set only when the store delivers this accepted order from its own
  /// account (see [providerDisplayCustomerPhone]).
  final String? phone;
  final String? addressTitle;
  final String? addressFormatted;
  final double lat;
  final double lng;
  final bool canView;
  final String? hiddenMessage;
  final bool nameOnly;

  /// Village (القرية) of the customer's address, shown as a badge.
  final String? village;

  /// The store's own pin, drawn with the customer's on the full-screen map.
  final double? storeLat;
  final double? storeLng;

  bool get hasCoords => lat != 0 || lng != 0;

  factory ClientDetailsViewData.fromOrderRow(ProviderMasterOrderRow row) {
    final address = providerDisplayDeliveryAddress(row.master, row.slice);

    return ClientDetailsViewData(
      name: providerDisplayCustomerName(
        row.master,
        row.slice,
        genericLabel: AppStrings.Orders.detailCustomer.tr,
      ),
      photoUrl: providerDisplayCustomerPhotoUrl(row.master, row.slice),
      phone: providerDisplayCustomerPhone(row.master, row.slice),
      addressTitle: address.label?.trim(),
      addressFormatted: address.formattedAddress?.trim(),
      lat: address.lat,
      lng: address.lng,
      village: address.village,
      storeLat: row.slice.storeLocation?.lat,
      storeLng: row.slice.storeLocation?.lng,
      canView: row.canViewCustomerContact,
      hiddenMessage: AppStrings.Orders.pharmacyCustomerContactHidden.tr,
    );
  }
}

/// Shared client details card used by all provider order-detail screens.
/// Shows the customer's name and address. The phone number (with a call
/// button) appears only once the store has accepted an order it delivers
/// itself from this account; otherwise providers never get it.
class ClientDetailsCard extends StatelessWidget {
  const ClientDetailsCard({super.key, required this.data});

  final ClientDetailsViewData data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return OrderDetailSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OrderDetailSectionTitle(
            label: AppStrings.Orders.detailClient.tr,
            icon: PhosphorIconsRegular.userCircle,
          ),
          const SizedBox(height: AppSizes.spaceMd),
          if (!data.canView)
            CustomText(
              data.hiddenMessage ??
                  AppStrings.Orders.pharmacyCustomerContactHidden.tr,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurface.withValues(alpha: 0.75),
                  ),
            )
          else
            _ClientDetailsBody(data: data),
        ],
      ),
    );
  }
}

/// Store / pharmacy order detail adapter.
class OrderDetailClientDetailsCard extends StatelessWidget {
  const OrderDetailClientDetailsCard({super.key, required this.row});

  final ProviderMasterOrderRow row;

  @override
  Widget build(BuildContext context) {
    final finished = row.slice.isDelivered || row.slice.isTerminal;
    final data = ClientDetailsViewData.fromOrderRow(row);
    return ClientDetailsCard(
      data: finished
          ? ClientDetailsViewData(name: data.name, nameOnly: true)
          : data,
    );
  }
}

class _ClientDetailsBody extends StatelessWidget {
  const _ClientDetailsBody({required this.data});

  final ClientDetailsViewData data;

  /// The customer's address (and the store) on a full-screen map.
  Future<void> _openMap(BuildContext context) async {
    if (!data.hasCoords) {
      AppSnack.show(
        context,
        message: AppStrings.Orders.mapUnavailable.tr,
        state: AppSnackState.error,
        icon: ToukhIcons.error,
      );
      return;
    }
    final storeLat = data.storeLat;
    final storeLng = data.storeLng;
    final hasStore = storeLat != null &&
        storeLng != null &&
        (storeLat != 0 || storeLng != 0);
    final title = data.addressTitle?.trim().isNotEmpty == true
        ? data.addressTitle!.trim()
        : AppStrings.Orders.detailDropoff.tr;
    final village = data.village?.trim() ?? '';
    await showToukhFullScreenRouteMap(
      context,
      title: data.name,
      subtitle: data.addressFormatted ?? title,
      debugScreenName: 'provider_order_customer',
      footer: village.isEmpty
          ? null
          : Align(
              alignment: AlignmentDirectional.centerStart,
              child: ToukhVillageBadge(village: village),
            ),
      stops: [
        if (hasStore)
          ToukhRouteStop(
            id: 'store',
            position: LatLng(storeLat, storeLng),
            role: ToukhMapPinRole.provider,
            title: AppStrings.Orders.detailPickup.tr,
          ),
        ToukhRouteStop(
          id: 'customer',
          position: LatLng(data.lat, data.lng),
          role: ToukhMapPinRole.client,
          title: title,
          address: village.isNotEmpty ? village : (data.addressFormatted ?? ''),
        ),
      ],
    );
  }

  Future<void> _call(BuildContext context, String phone) async {
    final uri = Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^0-9+]'), ''));
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
      return;
    }
    await Clipboard.setData(ClipboardData(text: phone));
    if (!context.mounted) return;
    AppSnack.show(
      context,
      message: AppStrings.Orders.customerPhoneCopied.tr,
      state: AppSnackState.success,
      icon: ToukhIcons.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final phone = data.phone?.trim();
    final photoUrl = data.photoUrl?.trim();
    final hasPhoto = photoUrl != null && photoUrl.isNotEmpty;
    final addressTitle = data.addressTitle?.trim();
    final addressLine = data.addressFormatted?.trim();

    if (data.nameOnly) {
      return CustomText(
        data.name,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ToukhProfileAvatar(
              imageUrl: hasPhoto ? photoUrl : null,
              size: 56,
              backgroundColor: AppColors.appColor.withValues(alpha: 0.14),
            ),
            const SizedBox(width: AppSizes.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CustomText(
                    data.name,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  if (phone != null && phone.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    GestureDetector(
                      onLongPress: () async {
                        await Clipboard.setData(ClipboardData(text: phone));
                        if (!context.mounted) return;
                        AppSnack.show(
                          context,
                          message: AppStrings.Orders.customerPhoneCopied.tr,
                          state: AppSnackState.success,
                          icon: ToukhIcons.success,
                        );
                      },
                      child: Directionality(
                        // Keep the number left-to-right in Arabic too.
                        textDirection: TextDirection.ltr,
                        child: CustomText(
                          phone,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurface.withValues(alpha: 0.75),
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (phone != null && phone.isNotEmpty)
              IconButton.filledTonal(
                tooltip: AppStrings.Orders.callCustomer.tr,
                onPressed: () => _call(context, phone),
                icon: const Icon(PhosphorIconsRegular.phone),
              ),
          ],
        ),
        const SizedBox(height: AppSizes.spaceMd),
        Container(
          padding: const EdgeInsets.all(AppSizes.spaceMd),
          decoration: BoxDecoration(
            color: AppColors.thirdColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(ToukhIcons.location, color: Theme.of(context).colorScheme.primary, size: 22),
              const SizedBox(width: AppSizes.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CustomText(
                      (addressTitle != null && addressTitle.isNotEmpty)
                          ? addressTitle
                          : AppStrings.Orders.detailDropoff.tr,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 4),
                    CustomText(
                      (addressLine != null && addressLine.isNotEmpty)
                          ? addressLine
                          : AppStrings.Orders.noAddress.tr,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65),
                          ),
                    ),
                    if (data.village?.trim().isNotEmpty == true) ...[
                      const SizedBox(height: 6),
                      ToukhVillageBadge(village: data.village, compact: true),
                    ],
                    if (data.hasCoords) ...[
                      const SizedBox(height: 2),
                      CustomText(
                        '${data.lat.toStringAsFixed(5)}, ${data.lng.toStringAsFixed(5)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.onSurface.withValues(alpha: 0.5),
                              fontSize: 11,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (data.hasCoords) ...[
          const SizedBox(height: AppSizes.spaceSm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => _openMap(context),
              icon: Icon(
                ToukhIcons.location,
                size: 18,
                color: Theme.of(context).colorScheme.primary,
              ),
              label: CustomText(
                AppStrings.Orders.viewOnMap.tr,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.appColor,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
