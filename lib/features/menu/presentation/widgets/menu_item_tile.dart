import 'package:flutter/material.dart';
import 'package:toukh_provider/domain/entities/menu_item.dart';
import 'package:toukh_ui/toukh_ui.dart';
import 'package:toukh_provider/core/utils/egp_label.dart';
import 'package:get/get.dart';
import 'package:toukh_provider/l10n/app_strings.dart';

/// Professional menu item row for the provider menu builder.
class MenuItemTile extends StatelessWidget {
  const MenuItemTile({
    super.key,
    required this.item,
    required this.onTap,
    required this.onDelete,
    this.onDealChanged,
    this.showDivider = true,
  });

  final MenuItemEntity item;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  /// Saves the item after a deal quick action (pause, resume, remove, make
  /// it an offer). Null hides the actions.
  final ValueChanged<MenuItemEntity>? onDealChanged;
  final bool showDivider;

  static const double _thumbSize = 88;

  double? get _fromPrice {
    if (item.sizes.isEmpty) return null;
    return item.sizes
        .map(
          (s) => item.discountLiveNow ? item.effectivePriceFor(s) : s.priceEgp,
        )
        .reduce((a, b) => a < b ? a : b);
  }

  double? get _fromOriginal {
    if (item.sizes.isEmpty) return null;
    return item.sizes.map((s) => s.priceEgp).reduce((a, b) => a < b ? a : b);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final desc = item.description?.trim();
    final url = item.imageUrl?.trim();
    final from = _fromPrice;
    final original = _fromOriginal;
    final multiSize = item.sizes.length > 1;
    final dimmed = !item.isAvailable;

    return Opacity(
      opacity: dimmed ? 0.55 : 1,
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                      child: SizedBox(
                        width: _thumbSize,
                        height: _thumbSize,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            url != null && url.isNotEmpty
                                ? HavitNetworkImage(
                                    imageUrl: url,
                                    fit: BoxFit.cover,
                                  )
                                : ColoredBox(
                                    color: AppColors.appColor
                                        .withValues(alpha: 0.08),
                                    child: Icon(
                                      ToukhIcons.restaurant,
                                      size: 28,
                                      color: AppColors.secondColor
                                          .withValues(alpha: 0.4),
                                    ),
                                  ),
                            if (item.discountLiveNow ||
                                item.dealStatus == MenuItemDealStatus.live)
                              Positioned(
                                top: 6,
                                left: 6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.secondColor,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    menuItemOfferBadgeLabel(
                                      offerType: item.discountLiveNow
                                          ? item.offerType
                                          : MenuItemOfferType.none,
                                      discountPercent: item.discountPercent,
                                      offerFallback:
                                          ToukhDealStrings.offerBadge.tr,
                                    ),
                                    style: t.labelSmall?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(width: AppSizes.spaceMd),
                    Expanded(
                      child: SizedBox(
                        height: _thumbSize,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: CustomText(
                                    item.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: t.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      height: 1.25,
                                      fontFamily: AppFonts.family,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 32,
                                    minHeight: 32,
                                  ),
                                  tooltip: AppStrings.Common.delete.tr,
                                  icon: Icon(
                                    ToukhIcons.delete,
                                    size: 18,
                                    color:
                                        scheme.error.withValues(alpha: 0.75),
                                  ),
                                  onPressed: onDelete,
                                ),
                                if (onDealChanged != null)
                                  _DealMenu(
                                    item: item,
                                    onChanged: onDealChanged!,
                                  ),
                              ],
                            ),
                            if (item.deal.isDeal)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: MenuItemDealStatusChip(deal: item.deal),
                              ),
                            if (!item.isAvailable)
                              CustomText(
                                'Unavailable',
                                style: t.labelSmall?.copyWith(
                                  color: scheme.error,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            if (desc != null &&
                                desc.isNotEmpty &&
                                !item.deal.isDeal) ...[
                              const SizedBox(height: 4),
                              CustomText(
                                desc,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.bodySmall?.copyWith(
                                  color: scheme.onSurface
                                      .withValues(alpha: 0.58),
                                  height: 1.3,
                                ),
                              ),
                            ],
                            const Spacer(),
                            Row(
                              children: [
                                if (from != null) ...[
                                  CustomText(
                                    multiSize
                                        ? AppStrings.Catalog.priceFrom.trParams({
                                            'price': egpLabel(from.toStringAsFixed(0)),
                                          })
                                        : egpLabel(from.toStringAsFixed(0)),
                                    style: t.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.secondColor,
                                    ),
                                  ),
                                  if (item.discountLiveNow &&
                                      original != null &&
                                      original > from) ...[
                                    const SizedBox(width: 6),
                                    Text(
                                      egpLabel(original.toStringAsFixed(0)),
                                      style: t.labelSmall?.copyWith(
                                        decoration: TextDecoration.lineThrough,
                                        color: scheme.onSurface
                                            .withValues(alpha: 0.45),
                                      ),
                                    ),
                                  ],
                                ],
                                if (item.sizes.length > 1) ...[
                                  const SizedBox(width: 8),
                                  CustomText(
                                    '${item.sizes.length} sizes',
                                    style: t.labelSmall?.copyWith(
                                      color: scheme.onSurface
                                          .withValues(alpha: 0.45),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                const Spacer(),
                                Icon(
                                  PhosphorIconsRegular.caretRight,
                                  size: 16,
                                  color:
                                      scheme.onSurface.withValues(alpha: 0.3),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (showDivider)
            Divider(
              height: 1,
              thickness: 0.5,
            ),
        ],
      ),
    );
  }
}

/// Deal quick actions on a menu row.
class _DealMenu extends StatelessWidget {
  const _DealMenu({required this.item, required this.onChanged});

  final MenuItemEntity item;
  final ValueChanged<MenuItemEntity> onChanged;

  Future<void> _end(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ToukhDealStrings.actionEnd.tr),
        content: Text(ToukhDealStrings.actionEndConfirm.tr),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: CustomText(AppStrings.Common.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(ToukhDealStrings.actionEnd.tr),
          ),
        ],
      ),
    );
    if (ok != true) return;
    onChanged(item.copyWith(clearOffer: true, deal: MenuItemDeal.none));
  }

  @override
  Widget build(BuildContext context) {
    final status = item.dealStatus;
    final scheme = Theme.of(context).colorScheme;
    return PopupMenuButton<String>(
      tooltip: ToukhDealStrings.filterDeals.tr,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 180),
      icon: Icon(
        status == MenuItemDealStatus.none
            ? PhosphorIconsRegular.tag
            : PhosphorIconsFill.tag,
        size: 18,
        color: status == MenuItemDealStatus.live
            ? AppColors.appColor
            : scheme.onSurface.withValues(alpha: 0.5),
      ),
      onSelected: (action) {
        switch (action) {
          case 'make':
            onChanged(
              item.copyWith(
                deal: MenuItemDeal(isDeal: true, startsAt: DateTime.now()),
              ),
            );
          case 'pause':
            onChanged(item.copyWith(deal: item.deal.copyWith(paused: true)));
          case 'resume':
            onChanged(item.copyWith(deal: item.deal.copyWith(paused: false)));
          case 'end':
            _end(context);
        }
      },
      itemBuilder: (_) => [
        if (status == MenuItemDealStatus.none)
          PopupMenuItem(
            value: 'make',
            child: Text(ToukhDealStrings.actionMakeDeal.tr),
          ),
        if (status == MenuItemDealStatus.live ||
            status == MenuItemDealStatus.scheduled)
          PopupMenuItem(
            value: 'pause',
            child: Text(ToukhDealStrings.actionPause.tr),
          ),
        if (status == MenuItemDealStatus.paused)
          PopupMenuItem(
            value: 'resume',
            child: Text(ToukhDealStrings.actionResume.tr),
          ),
        if (status != MenuItemDealStatus.none)
          PopupMenuItem(
            value: 'end',
            child: Text(ToukhDealStrings.actionEnd.tr),
          ),
      ],
    );
  }
}
