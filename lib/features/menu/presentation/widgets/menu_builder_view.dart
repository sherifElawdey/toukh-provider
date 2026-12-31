import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart';
import 'package:toukh_provider/domain/entities/menu_item.dart';
import 'package:toukh_provider/features/auth/cubit/auth_cubit.dart';
import 'package:toukh_provider/features/menu/presentation/cubit/menu_builder_cubit.dart';
import 'package:toukh_provider/features/menu/presentation/cubit/menu_builder_state.dart';
import 'package:toukh_provider/features/menu/presentation/models/menu_item_editor_result.dart';
import 'package:toukh_provider/features/menu/presentation/menu_arrange_screen.dart';
import 'package:toukh_provider/features/menu/presentation/menu_public_url.dart';
import 'package:toukh_provider/features/menu/presentation/sheets/add_category_sheet.dart';
import 'package:toukh_provider/features/menu/presentation/sheets/bulk_add_items_sheet.dart';
import 'package:toukh_provider/features/menu/presentation/catalog/catalog_menu_actions.dart';
import 'package:toukh_provider/features/menu/presentation/catalog/catalog_picker_screen.dart';
import 'package:toukh_provider/features/menu/presentation/catalog/dish_catalog_browser_screen.dart';
import 'package:toukh_provider/features/menu/presentation/catalog/supermarket_catalog_picker_screen.dart';
import 'package:toukh_provider/features/menu/presentation/sheets/menu_qr_sheet.dart';
import 'package:toukh_provider/features/menu/presentation/sheets/add_or_edit_item_sheet.dart';
import 'package:toukh_provider/features/menu/presentation/widgets/menu_category_filter_chips.dart';
import 'package:toukh_provider/features/menu/presentation/widgets/menu_category_section_card.dart';
import 'package:toukh_provider/features/menu/presentation/widgets/menu_empty_categories_placeholder.dart';
import 'package:toukh_provider/l10n/app_strings.dart';
import 'package:toukh_ui/toukh_ui.dart';

class MenuBuilderView extends StatelessWidget {
  const MenuBuilderView({super.key});

  Future<void> _editCuisines(BuildContext context) async {
    final auth = context.read<AuthCubit>();
    final state = auth.state;
    if (state is! Authenticated || !state.profile.isRestaurantShop) return;
    var selected = List<String>.from(state.profile.cuisineTags);
    final saved = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusXl),
        ),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(ctx).bottom,
              ),
              child: SizedBox(
                height: MediaQuery.sizeOf(ctx).height * 0.85,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: CustomText(
                              AppStrings.Registration.menuEditCuisines,
                              style: Theme.of(ctx)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(ctx),
                            icon: Icon(ToukhIcons.close),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: AppSizes.screenPadding,
                        children: [
                          CuisineTagsPicker(
                            selectedIds: selected,
                            onChanged: (ids) => setModal(() => selected = ids),
                            labelForTag: (tag) => tag.l10nKey.tr,
                            labelForGroup: (group) => group.l10nKey.tr,
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: AppSizes.screenPadding,
                      child: AppFilledButton(
                        text: AppStrings.Common.save,
                        onTap: () {
                          if (selected.isEmpty) {
                            AppSnack.show(
                              ctx,
                              message:
                                  AppStrings.Registration.cuisineRequired.tr,
                              state: AppSnackState.warning,
                              icon: ToukhIcons.category,
                            );
                            return;
                          }
                          Navigator.pop(ctx, selected);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (saved == null || !context.mounted) return;
    try {
      await context.withAppLoading(() => auth.updateCuisineTags(saved));
    } catch (e) {
      if (!context.mounted) return;
      AppSnack.show(
        context,
        message: e.toString(),
        state: AppSnackState.error,
        icon: ToukhIcons.error,
      );
    }
  }

  /// Saves a deal quick action from an item row.
  Future<void> _updateItem(BuildContext context, MenuItemEntity item) async {
    final err = await context.withAppLoading(
      () => context.read<MenuBuilderCubit>().updateItem(item),
    );
    if (!context.mounted) return;
    AppSnack.show(
      context,
      message: err ?? AppStrings.Common.success.tr,
      state: err == null ? AppSnackState.success : AppSnackState.error,
      icon: err == null ? ToukhIcons.success : ToukhIcons.error,
    );
  }

  Future<void> _showBulkAddSheet(BuildContext context, String category) async {
    final results = await showBulkAddItemsSheet(context, category: category);
    if (results == null || results.isEmpty || !context.mounted) return;
    final err = await context.withAppLoading(
      () => context.read<MenuBuilderCubit>().addBulkEditorResults(results),
    );
    if (!context.mounted) return;
    if (err != null) {
      AppSnack.show(
        context,
        message: err,
        state: AppSnackState.error,
        icon: ToukhIcons.error,
      );
      return;
    }
    AppSnack.show(
      context,
      message: AppStrings.Registration.bulkAddSaved.trParams({
        'count': '${results.length}',
      }),
      icon: ToukhIcons.success,
    );
  }

  Future<void> _showAddCategorySheet(BuildContext context) async {
    final cubit = context.read<MenuBuilderCubit>();
    final name = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AddCategorySheet(
        existingTitles: List.of(cubit.state.categories),
      ),
    );
    if (!context.mounted) return;
    if (name == null || name.trim().isEmpty) return;
    final t = name.trim();
    if (cubit.state.categories.any((c) => c.toLowerCase() == t.toLowerCase())) {
      AppSnack.show(
        context,
        message: AppStrings.Registration.duplicateCategory.tr,
        state: AppSnackState.warning,
        icon: ToukhIcons.category,
      );
      return;
    }
    final err = await context.withAppLoading(() => cubit.addCategory(t));
    if (!context.mounted) return;
    if (err != null) {
      AppSnack.show(
        context,
        message: err,
        state: AppSnackState.error,
        icon: ToukhIcons.error,
      );
    }
  }

  Future<void> _renameCategory(BuildContext context, String oldName) async {
    final cubit = context.read<MenuBuilderCubit>();
    final ctrl = TextEditingController(text: oldName);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: CustomText(AppStrings.Registration.renameCategory),
        content: AppTextField(
          controller: ctrl,
          labelText: AppStrings.Registration.categoryName,
          textInputAction: TextInputAction.done,
        ),
        actions: [
          AppTextButton(
            text: AppStrings.Common.cancel,
            onTap: () => Navigator.pop(ctx),
          ),
          AppFilledButton(
            text: AppStrings.Common.save,
            onTap: () {
              final v = ctrl.text.trim();
              if (v.isEmpty) return;
              if (cubit.state.categories.any(
                    (c) =>
                        c.toLowerCase() == v.toLowerCase() && c != oldName,
                  )) {
                AppSnack.show(
                  ctx,
                  message: AppStrings.Registration.duplicateCategory.tr,
                  state: AppSnackState.warning,
                  icon: ToukhIcons.category,
                );
                return;
              }
              Navigator.pop(ctx, v);
            },
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (!context.mounted || newName == null || newName == oldName) return;
    final err = await context.withAppLoading(
      () => cubit.renameCategory(oldName, newName),
    );
    if (!context.mounted) return;
    if (err != null) {
      AppSnack.show(
        context,
        message: err,
        state: AppSnackState.error,
        icon: ToukhIcons.error,
      );
    }
  }

  Future<void> _deleteCategory(BuildContext context, String name) async {
    final cubit = context.read<MenuBuilderCubit>();
    final n = cubit.state.countForCategory(name);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: CustomText(AppStrings.Registration.confirmDeleteCategory),
        content: CustomText(
          n > 0
              ? '${AppStrings.Registration.confirmDeleteCategory.tr}\n'
                  '($n ${n == 1 ? 'item' : 'items'})'
              : AppStrings.Registration.confirmDeleteCategory.tr,
          style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                color: Theme.of(ctx).colorScheme.onSurface.withValues(alpha: 0.8),
              ),
        ),
        actions: [
          AppTextButton(
            text: AppStrings.Common.cancel,
            onTap: () => Navigator.pop(ctx, false),
          ),
          AppFilledButton(
            text: AppStrings.Common.delete,
            color: Theme.of(ctx).colorScheme.error,
            foregroundColor: Theme.of(ctx).colorScheme.onError,
            onTap: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final err = await context.withAppLoading(() => cubit.deleteCategory(name));
    if (!context.mounted) return;
    if (err != null) {
      AppSnack.show(
        context,
        message: err,
        state: AppSnackState.error,
        icon: ToukhIcons.error,
      );
    }
  }

  /// Section for an item added outside a category card.
  String _defaultSection(BuildContext context) {
    final s = context.read<MenuBuilderCubit>().state;
    return s.selectedCategory ??
        (s.categories.isNotEmpty
            ? s.categories.first
            : AppStrings.Catalog.otherSection.tr);
  }

  /// Catalog shops add through the master catalog; its "not in the catalog"
  /// link falls back to the manual item sheet.
  void _openCatalog(
    BuildContext context, {
    required _ShopCatalog catalog,
    String? category,
  }) {
    void addCustom() => _showItemSheet(
      context,
      initialCategory: category ?? _defaultSection(context),
      allowNewCategory: true,
    );
    switch (catalog) {
      case _ShopCatalog.supermarket:
        final auth = context.read<AuthCubit>().state;
        openSupermarketCatalogPicker(
          context,
          onAddCustom: addCustom,
          aisles: auth is Authenticated ? auth.profile.catalogAisles : null,
        );
      case _ShopCatalog.cleaning:
        openCleaningCatalogPicker(context, onAddCustom: addCustom);
      case _ShopCatalog.produce:
        openCatalogPicker(context, onAddCustom: addCustom);
    }
  }

  Future<void> _showItemSheet(
    BuildContext context, {
    required String initialCategory,
    MenuItemEntity? existing,
    bool allowNewCategory = false,
  }) async {
    final cubit = context.read<MenuBuilderCubit>();
    if (cubit.state.categories.isEmpty && !allowNewCategory) {
      AppSnack.show(
        context,
        message: AppStrings.Registration.addFirstCategoryHint.tr,
        state: AppSnackState.warning,
        icon: ToukhIcons.category,
      );
      return;
    }
    final merged = List<String>.from(cubit.state.categories);
    if (merged.isEmpty) merged.add(initialCategory);
    final extra = existing?.category;
    if (extra != null &&
        extra.isNotEmpty &&
        !merged.any((c) => c.toLowerCase() == extra.toLowerCase())) {
      merged.add(extra);
    }
    final ic = merged.any((c) => c == initialCategory)
        ? initialCategory
        : merged.first;
    final auth = context.read<AuthCubit>().state;
    final canBrowseDishes =
        existing == null && auth is Authenticated && auth.profile.isRestaurantShop;
    final dishesInMenu = {
      for (final item in cubit.state.items) ?item.dishCatalogId,
    };

    final result = await showModalBottomSheet<MenuItemEditorResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AddOrEditItemSheet(
        categories: merged,
        initialCategory: ic,
        existing: existing,
        onBrowseDishes: canBrowseDishes
            ? (sheetContext) =>
                  openDishCatalogBrowser(sheetContext, inMenu: dishesInMenu)
            : null,
      ),
    );
    if (!context.mounted || result == null) return;

    final err = await context.withAppLoading(() async {
      return context.read<MenuBuilderCubit>().commitItemEditorResult(result);
    });
    if (!context.mounted) return;
    if (err != null) {
      AppSnack.show(
        context,
        message: err,
        state: AppSnackState.error,
        icon: ToukhIcons.upload,
      );
      return;
    }
    final s = context.read<AuthCubit>().state;
    if (s is AuthFailure) {
      AppSnack.show(
        context,
        message: s.message,
        state: AppSnackState.error,
        icon: ToukhIcons.error,
      );
      await context.read<AuthCubit>().dismissFailure();
    }
  }

  Future<void> _confirmDeleteItem(
    BuildContext context,
    MenuItemEntity item,
  ) async {
    final cubit = context.read<MenuBuilderCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: CustomText(AppStrings.Registration.confirmDeleteItem),
        actions: [
          AppTextButton(
            text: AppStrings.Common.cancel,
            onTap: () => Navigator.pop(ctx, false),
          ),
          AppFilledButton(
            text: AppStrings.Common.delete,
            color: Theme.of(ctx).colorScheme.error,
            foregroundColor: Theme.of(ctx).colorScheme.onError,
            onTap: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final err = await context.withAppLoading(() => cubit.removeItem(item.id));
    if (!context.mounted) return;
    if (err != null) {
      AppSnack.show(
        context,
        message: err,
        state: AppSnackState.error,
        icon: ToukhIcons.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    final isRestaurant =
        authState is Authenticated && authState.profile.isRestaurantShop;
    final isSupermarket =
        authState is Authenticated && authState.profile.usesSupermarketCatalog;
    final usesCatalog =
        authState is Authenticated && authState.profile.usesGroceryCatalog;
    final isCleaning =
        authState is Authenticated && authState.profile.usesCleaningCatalog;

    return BlocBuilder<MenuBuilderCubit, MenuBuilderState>(
      builder: (context, state) {
        return Scaffold(
          body: Column(
            children: [
              if (isRestaurant)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: AppTextButton(
                      text: AppStrings.Registration.menuEditCuisines,
                      icon: PhosphorIconsRegular.tag,
                      size: AppButtonSize.small,
                      onTap: () => _editCuisines(context),
                    ),
                  ),
                ),
              Expanded(
                child: ToukhRefresh(
                  onRefresh: () => _refresh(context),
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      if (authState is Authenticated)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                            child: _MenuQrTile(
                              onTap: () => showMenuQrSheet(
                                context,
                                url: publicMenuUrl(authState.profile),
                                name: authState.profile.name,
                              ),
                            ),
                          ),
                        ),
                      if (isSupermarket)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                            child: _CatalogTile(
                              titleKey: AppStrings.Catalog.addFromSupermarketCatalog,
                              hintKey: AppStrings.Catalog.addFromSupermarketCatalogHint,
                              onTap: () => _openCatalog(
                                context,
                                catalog: _ShopCatalog.supermarket,
                              ),
                            ),
                          ),
                        ),
                      if (isCleaning)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                            child: _CatalogTile(
                              titleKey: AppStrings.Catalog.addFromCleaningCatalog,
                              hintKey: AppStrings.Catalog.addFromCleaningCatalogHint,
                              onTap: () => _openCatalog(
                                context,
                                catalog: _ShopCatalog.cleaning,
                              ),
                            ),
                          ),
                        ),
                      if (usesCatalog)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                            child: _CatalogTile(
                              titleKey: AppStrings.Catalog.addFromCatalog,
                              hintKey: AppStrings.Catalog.addFromCatalogHint,
                              onTap: () => _openCatalog(
                                context,
                                catalog: _ShopCatalog.produce,
                              ),
                            ),
                          ),
                        ),
                      if (state.categories.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: MenuEmptyCategoriesPlaceholder(
                            onAddCategory: () => _showAddCategorySheet(context),
                          ),
                        )
                      else ...[
                        SliverToBoxAdapter(
                          child: Padding(
                            padding:
                                const EdgeInsets.only(top: AppSizes.spaceSm),
                            child: MenuCategoryFilterChips(
                              categories: state.categories,
                              selectedCategory: state.selectedCategory,
                              countForCategory: state.countForCategory,
                              onAllSelected: () => context
                                  .read<MenuBuilderCubit>()
                                  .toggleFilterAll(),
                              onCategoryToggle: (cat) => context
                                  .read<MenuBuilderCubit>()
                                  .toggleFilterCategory(cat),
                              onAddCategory: () =>
                                  _showAddCategorySheet(context),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: AppTextButton(
                                text: AppStrings.Registration.menuArrange,
                                icon: PhosphorIconsRegular.arrowsDownUp,
                                size: AppButtonSize.small,
                                onTap: () => openMenuArrange(context),
                              ),
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: AppSizes.screenHorizontal,
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final cat = state.visibleCategories[index];
                                return Padding(
                                  padding:
                                      EdgeInsets.only(bottom: AppSizes.spaceMd),
                                  child: MenuCategorySectionCard(
                                    category: cat,
                                    itemCount: state.countForCategory(cat),
                                    items: state.itemsInCategory(cat),
                                    onAddItem: () => usesCatalog || isCleaning
                                        ? _openCatalog(
                                            context,
                                            catalog: isCleaning
                                                ? _ShopCatalog.cleaning
                                                : isSupermarket
                                                ? _ShopCatalog.supermarket
                                                : _ShopCatalog.produce,
                                            category: cat,
                                          )
                                        : _showItemSheet(
                                            context,
                                            initialCategory: cat,
                                          ),
                                    onBulkAdd: usesCatalog
                                        ? null
                                        : () => _showBulkAddSheet(context, cat),
                                    onEditItem: (e) => e.isFromCatalog
                                        ? editCatalogMenuItem(context, e)
                                        : _showItemSheet(
                                            context,
                                            initialCategory: cat,
                                            existing: e,
                                          ),
                                    onDeleteItem: (e) =>
                                        _confirmDeleteItem(context, e),
                                    onUpdateItem: (e) =>
                                        _updateItem(context, e),
                                    onArrangeItems: () =>
                                        openMenuArrangeItems(context, cat),
                                    onRenameCategory: () =>
                                        _renameCategory(context, cat),
                                    onDeleteCategory: () =>
                                        _deleteCategory(context, cat),
                                  ),
                                );
                              },
                              childCount: state.visibleCategories.length,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _refresh(BuildContext context) async {
    await context.read<MenuBuilderCubit>().refresh();
    await Future<void>.delayed(const Duration(milliseconds: 450));
  }
}

class _MenuQrTile extends StatelessWidget {
  const _MenuQrTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      child: ListTile(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        ),
        leading: Icon(ToukhIcons.qrCode, color: scheme.primary),
        title: CustomText(
          AppStrings.Registration.menuQr,
          fontWeight: FontWeight.w700,
        ),
        subtitle: CustomText(AppStrings.Registration.menuQrHint),
        trailing: Icon(ToukhIcons.chevronRight),
        onTap: onTap,
      ),
    );
  }
}

/// Master catalog a shop adds menu items from.
enum _ShopCatalog { produce, supermarket, cleaning }

class _CatalogTile extends StatelessWidget {
  const _CatalogTile({
    required this.titleKey,
    required this.hintKey,
    required this.onTap,
  });

  final String titleKey;
  final String hintKey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: AppColors.success.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      child: ListTile(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        ),
        leading: Icon(ToukhIcons.store, color: AppColors.success),
        title: CustomText(
          titleKey,
          fontWeight: FontWeight.w700,
        ),
        subtitle: CustomText(
          hintKey,
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        trailing: Icon(ToukhIcons.chevronRight),
        onTap: onTap,
      ),
    );
  }
}
