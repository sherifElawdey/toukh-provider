import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart';
import 'package:toukh_provider/core/utils/english_price_input.dart';
import 'package:toukh_provider/di/service_locator.dart';
import 'package:toukh_provider/features/auth/cubit/auth_cubit.dart';
import 'package:toukh_provider/features/orders/cubit/provider_orders_cubit.dart';
import 'package:toukh_provider/features/orders/presentation/widgets/network_image_zoom_sheet.dart';
import 'package:toukh_provider/l10n/app_strings.dart';
import 'package:toukh_ui/toukh_ui.dart';

/// Bottom inset for snacks shown from modal sheets over the provider shell nav.
const _kShellSnackBottomInset = 100.0;

Future<bool?> showPharmacyApproveOrderSheet(
  BuildContext context, {
  required ProviderMasterOrderRow row,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => BlocProvider.value(
      value: getIt<ProviderOrdersCubit>(),
      child: _PharmacyApproveOrderSheet(row: row),
    ),
  );
}

class _PharmacyApproveOrderSheet extends StatefulWidget {
  const _PharmacyApproveOrderSheet({required this.row});

  final ProviderMasterOrderRow row;

  @override
  State<_PharmacyApproveOrderSheet> createState() =>
      _PharmacyApproveOrderSheetState();
}

class _PharmacyApproveOrderSheetState
    extends State<_PharmacyApproveOrderSheet> {
  final _note = TextEditingController();
  final _subtotal = TextEditingController();
  late final Set<String> _approvedIds;
  late final double _deliveryFee;
  late final bool _offersDelivery;

  /// Own delivery priced by Havit: the server adds the fee to the quote.
  late final bool _appPricedDelivery;
  bool _submitting = false;
  bool _closed = false;

  /// The pharmacist typed their own total: stop filling it from offers.
  bool _subtotalEdited = false;

  @override
  void initState() {
    super.initState();
    final items = widget.row.slice.items;
    _approvedIds = {
      for (final item in items)
        if ((item.requestItemId ?? item.itemId ?? item.name).isNotEmpty)
          item.requestItemId ?? item.itemId ?? item.name,
    };
    final auth = context.read<AuthCubit>().state;
    final dc = auth is Authenticated ? auth.profile.deliveryConfig : null;
    _offersDelivery = dc?.offersDelivery ?? false;
    _appPricedDelivery = dc?.usesAppPricing ?? false;
    // Pharmacy own delivery fee only when the pharmacy offers delivery.
    // Havit-priced and courier fees are calculated on the server.
    _deliveryFee = _offersDelivery && !_appPricedDelivery
        ? (dc?.isFree == true ? 0 : (dc?.priceEgp ?? 0))
        : 0;
    _subtotal.text = _priceText(_offersTotal);
  }

  static String _priceText(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  String _lineId(ProviderOrderSliceLineItem item) =>
      item.requestItemId ?? item.itemId ?? item.name;

  /// Offer price × pieces of the approved offer lines.
  double get _offersTotal => _items
      .where((i) => i.isPharmacyOffer && _approvedIds.contains(_lineId(i)))
      .fold(0.0, (sum, i) => sum + i.offerTotalEgp);

  bool get _hasOffers => _items.any((i) => i.isPharmacyOffer);

  void _refillSubtotal() {
    if (_subtotalEdited || !_hasOffers) return;
    _subtotal.text = _priceText(_offersTotal);
  }

  @override
  void dispose() {
    _note.dispose();
    _subtotal.dispose();
    super.dispose();
  }

  List<ProviderOrderSliceLineItem> get _items => widget.row.slice.items;

  bool get _isItemOrder => _items.isNotEmpty;

  String? get _prescriptionUrl =>
      widget.row.slice.prescriptionImageUrl ??
      widget.row.master.pharmacyRequest?.prescriptionImageUrl;

  void _showSnack(String message, {AppSnackState state = AppSnackState.error}) {
    AppSnack.show(
      context,
      message: message,
      state: state,
      bottomInset: _kShellSnackBottomInset,
    );
  }

  /// The quote is on the order: it left "pending" in the live orders list.
  /// The call can still fail or time out after the server saved it (e.g.
  /// while it notifies the customer), so this, not the call, closes the sheet.
  bool _quoteSaved(ProviderOrdersCubit cubit) {
    final row = cubit.orderById(widget.row.id);
    return row != null &&
        row.slice.providerState != ProviderSubState.pending.wireValue;
  }

  void _close() {
    if (_closed || !mounted) return;
    _closed = true;
    Navigator.of(context).pop(true);
  }

  Future<void> _submit() async {
    final subtotal = double.tryParse(_subtotal.text.replaceAll(',', '').trim());
    if (subtotal == null || subtotal < 0) {
      _showSnack(AppStrings.Orders.pharmacyQuoteSubtotalRequired.tr);
      return;
    }
    if (_isItemOrder && _approvedIds.isEmpty) {
      _showSnack(AppStrings.Orders.pharmacyQuoteSelectItems.tr);
      return;
    }

    setState(() => _submitting = true);
    final cubit = context.read<ProviderOrdersCubit>();
    await cubit.approvePharmacyRequest(
      orderId: widget.row.id,
      pharmacistNote: _note.text.trim(),
      approvedItemIds: _approvedIds.toList(),
      quotedSubtotalEgp: subtotal,
      quotedDeliveryFeeEgp: _deliveryFee,
    );
    if (!mounted || _closed) return;
    final err = cubit.state.errorMessage;
    if (err != null && !_quoteSaved(cubit)) {
      _showSnack(err);
      setState(() => _submitting = false);
      return;
    }
    _close();
  }

  @override
  Widget build(BuildContext context) {
    final bottom =
        MediaQuery.viewInsetsOf(context).bottom +
        MediaQuery.paddingOf(context).bottom;
    final t = Theme.of(context).textTheme;

    return BlocListener<ProviderOrdersCubit, ProviderOrdersState>(
      listenWhen: (previous, current) => _submitting && !_closed,
      listener: (context, _) {
        if (_quoteSaved(context.read<ProviderOrdersCubit>())) _close();
      },
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSizes.spaceBase,
          AppSizes.spaceSm,
          AppSizes.spaceBase,
          bottom + AppSizes.spaceBase,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CustomText(
                AppStrings.Orders.pharmacyApproveTitle.tr,
                style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: AppSizes.spaceMd),
              if (_prescriptionUrl != null && _prescriptionUrl!.isNotEmpty) ...[
                TappableNetworkImage(
                  imageUrl: _prescriptionUrl!,
                  height: 160,
                  width: double.infinity,
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                ),
                const SizedBox(height: AppSizes.spaceMd),
              ],
              if (_isItemOrder)
                ..._items.map((item) {
                  final id = item.requestItemId ?? item.itemId ?? item.name;
                  final checked = _approvedIds.contains(id);
                  return CheckboxListTile(
                    value: checked,
                    onChanged: (v) {
                      setState(() {
                        if (v == true) {
                          _approvedIds.add(id);
                        } else {
                          _approvedIds.remove(id);
                        }
                        _refillSubtotal();
                      });
                    },
                    title: CustomText(item.name),
                    subtitle: item.isPharmacyOffer
                        ? CustomText(
                            '${ToukhDealStrings.pharmacyOfferLine.trParams({
                              'price': ToukhDealStrings.priceEgp.trParams({
                                'price': _priceText(item.offerPriceEgp!),
                              }),
                            })} × ${item.quantity}',
                            style: TextStyle(
                              color: AppColors.secondColor,
                              fontWeight: FontWeight.w700,
                            ),
                          )
                        : CustomText(item.displayQuantity),
                    secondary: item.imageUrl != null
                        ? TappableNetworkImage(
                            imageUrl: item.imageUrl!,
                            width: 40,
                            height: 40,
                            borderRadius: BorderRadius.circular(
                              AppSizes.radiusSm,
                            ),
                          )
                        : null,
                    contentPadding: EdgeInsets.zero,
                  );
                }),
              const SizedBox(height: AppSizes.spaceSm),
              CustomText(
                AppStrings.Orders.pharmacyPharmacistNote.tr,
                style: t.labelLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSizes.spaceXs),
              TextField(
                controller: _note,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: AppStrings.Orders.pharmacyPharmacistNoteHint.tr,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.spaceMd),
              if (_hasOffers) ...[
                CustomText(
                  ToukhDealStrings.pharmacyOfferQuoteHint.tr,
                  style: t.bodySmall?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: AppSizes.spaceXs),
              ],
              TextField(
                controller: _subtotal,
                onChanged: (_) => _subtotalEdited = true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: EnglishPriceInput.formatters,
                decoration: InputDecoration(
                  labelText: AppStrings.Orders.pharmacyQuoteSubtotal.tr,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.spaceSm),
              if (_appPricedDelivery)
                CustomText(
                  AppStrings.Orders.pharmacyQuoteAppFeeHint.tr,
                  style: t.bodySmall?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                )
              else if (_offersDelivery)
                CustomText(
                  AppStrings.Orders.pharmacyQuoteDeliveryFee.trParams({
                    'fee': _deliveryFee.toStringAsFixed(0),
                  }),
                  style: t.bodySmall,
                )
              else
                CustomText(
                  AppStrings.Orders.pharmacyQuoteCourierFeeHint.tr,
                  style: t.bodySmall?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
              const SizedBox(height: AppSizes.spaceLg),
              AppFilledButton(
                text: AppStrings.Orders.pharmacyAcceptOrder.tr,
                status: _submitting
                    ? AppButtonStatus.loading
                    : AppButtonStatus.enabled,
                onTap: _submitting ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
