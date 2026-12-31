import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:toukh_provider/core/storage/media_upload_service.dart';
import 'package:toukh_provider/domain/entities/menu_item.dart';
import 'package:toukh_provider/domain/repositories/auth_repository.dart';
import 'package:toukh_provider/domain/repositories/provider_menu_repository.dart';
import 'package:toukh_provider/features/auth/cubit/auth_cubit.dart';
import 'package:toukh_provider/features/menu/presentation/cubit/menu_builder_state.dart';
import 'package:toukh_provider/features/menu/presentation/models/menu_item_editor_result.dart';
import 'package:get/get.dart';
import 'package:toukh_provider/l10n/app_strings.dart';

class MenuBuilderCubit extends Cubit<MenuBuilderState> {
  MenuBuilderCubit({
    required AuthCubit authCubit,
    required AuthRepository authRepository,
    required MediaUploadService mediaUploadService,
    required ProviderMenuRepository menuRepository,
  })  : _authCubit = authCubit,
        _authRepository = authRepository,
        _media = mediaUploadService,
        _menuRepository = menuRepository,
        super(MenuBuilderState.empty);

  final AuthCubit _authCubit;
  final AuthRepository _authRepository;
  final MediaUploadService _media;
  final ProviderMenuRepository _menuRepository;

  StreamSubscription<ProviderMenuSnapshot>? _menuSub;

  String? get _uid {
    final auth = _authCubit.state;
    if (auth is! Authenticated) return null;
    return auth.user.uid;
  }

  void seedFromAuthOnce() {
    if (state.seededFromProfile) return;
    final auth = _authCubit.state;
    if (auth is! Authenticated) return;

    final uid = auth.user.uid;

    unawaited(_startMenuStream(uid, auth.profile.menuItems));
  }

  /// Re-bind the menu stream so the latest snapshot is fetched again.
  Future<void> refresh() async {
    final uid = _uid;
    if (uid == null) return;
    await _startMenuStream(uid, null);
  }

  Future<void> _startMenuStream(
    String uid,
    List<MenuItemEntity>? legacyItems,
  ) async {
    try {
      await _menuRepository.migrateFromProfileArrayIfNeeded(uid, legacyItems);
    } catch (_) {
      // Stream will reflect partial state; UI can retry saves.
    }

    await _menuSub?.cancel();
    _menuSub = _menuRepository.watchMenu(uid).listen(
      (snapshot) {
        if (isClosed) return;
        final selected = state.selectedCategory;
        final nextSelected = selected != null && snapshot.categories.contains(selected)
            ? selected
            : (snapshot.categories.isEmpty ? null : snapshot.categories.first);
        emit(
          MenuBuilderState(
            categories: snapshot.categories,
            items: snapshot.items,
            selectedCategory: nextSelected,
            seededFromProfile: true,
          ),
        );
      },
      onError: (_) {
        if (!isClosed) {
          emit(state.copyWith(seededFromProfile: true));
        }
      },
    );
  }

  void toggleFilterAll() {
    emit(state.copyWith(clearSelectedCategory: true));
  }

  void toggleFilterCategory(String cat) {
    final deselect = state.selectedCategory == cat;
    emit(
      state.copyWith(
        updateSelectedCategory: true,
        selectedCategory: deselect ? null : cat,
      ),
    );
  }

  Future<String?> addCategory(String name) async {
    final uid = _uid;
    if (uid == null) return AppStrings.Common.notSignedIn.tr;
    try {
      await _menuRepository.upsertCategory(uid, name);
      emit(
        state.copyWith(
          updateSelectedCategory: true,
          selectedCategory: name,
        ),
      );
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Moves a category, showing it at once; a failed save puts it back.
  Future<String?> moveCategory(int from, int to) async {
    final uid = _uid;
    if (uid == null) return AppStrings.Common.notSignedIn.tr;
    final before = state.categories;
    final next = [...before];
    next.insert(to > from ? to - 1 : to, next.removeAt(from));
    emit(state.copyWith(categories: next));
    try {
      await _menuRepository.reorderCategories(uid, next);
      return null;
    } catch (e) {
      if (!isClosed) emit(state.copyWith(categories: before));
      return e.toString();
    }
  }

  /// Moves an item inside [category]; a failed save puts it back.
  Future<String?> moveItem(String category, int from, int to) async {
    final uid = _uid;
    if (uid == null) return AppStrings.Common.notSignedIn.tr;
    final before = state.items;
    final inCategory = state.itemsInCategory(category);
    inCategory.insert(to > from ? to - 1 : to, inCategory.removeAt(from));
    emit(state.copyWith(items: [
      ...before.where((e) => e.category != category),
      ...inCategory,
    ]));
    try {
      await _menuRepository.reorderItems(
        uid,
        category,
        [for (final e in inCategory) e.id],
      );
      return null;
    } catch (e) {
      if (!isClosed) emit(state.copyWith(items: before));
      return e.toString();
    }
  }

  Future<String?> renameCategory(String oldName, String newName) async {
    final uid = _uid;
    if (uid == null) return AppStrings.Common.notSignedIn.tr;
    try {
      await _menuRepository.renameCategory(uid, oldName, newName);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> deleteCategory(String name) async {
    final uid = _uid;
    if (uid == null) return AppStrings.Common.notSignedIn.tr;
    try {
      await _menuRepository.deleteCategory(uid, name);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> removeItem(String id) async {
    final uid = _uid;
    if (uid == null) return AppStrings.Common.notSignedIn.tr;
    MenuItemEntity? item;
    for (final e in state.items) {
      if (e.id == id) {
        item = e;
        break;
      }
    }
    if (item == null) return null;
    try {
      await _menuRepository.deleteItem(uid, item);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Saves [item] as it is (quick deal actions from the menu list).
  Future<String?> updateItem(MenuItemEntity item) async {
    final uid = _uid;
    if (uid == null) return AppStrings.Common.notSignedIn.tr;
    try {
      await _menuRepository.upsertItem(uid, item);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> addBulkEditorResults(List<MenuItemEditorResult> results) async {
    if (results.isEmpty) return null;
    for (final result in results) {
      final err = await commitItemEditorResult(result);
      if (err != null) return err;
    }
    return null;
  }

  Future<String?> commitItemEditorResult(MenuItemEditorResult result) async {
    var entity = result.entity;

    if (result.clearImage && result.newImageFile == null) {
      entity = entity.copyWith(clearImage: true);
    }

    if (result.newImageFile != null) {
      final user = _authRepository.currentUser;
      if (user == null) return AppStrings.Common.notSignedIn.tr;
      try {
        final up = await _media.uploadImage(
          source: result.newImageFile!,
          objectPath: 'providers/${user.uid}/menu/${entity.id}.jpg',
        );
        entity = entity.copyWith(imageUrl: up.url);
      } catch (e) {
        return e.toString();
      }
    }

    final uid = _uid;
    if (uid == null) return AppStrings.Common.notSignedIn.tr;
    try {
      await _menuRepository.upsertItem(uid, entity);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> saveMenu({bool auto = false}) async {
    final uid = _uid;
    if (uid == null) {
      if (!auto) throw const MenuSaveNotSignedInException();
      return;
    }
    final hasItems = await _menuRepository.hasAnyItems(uid);
    if (!hasItems) {
      if (auto) return;
      throw const MenuSaveMinimumItemsException();
    }
    await _authCubit.markMenuRegistrationComplete();
  }

  @override
  Future<void> close() {
    unawaited(_menuSub?.cancel());
    return super.close();
  }
}

class MenuSaveMinimumItemsException implements Exception {
  const MenuSaveMinimumItemsException();

  @override
  String toString() => 'MenuSaveMinimumItemsException';
}

class MenuSaveNotSignedInException implements Exception {
  const MenuSaveNotSignedInException();

  @override
  String toString() => 'MenuSaveNotSignedInException';
}
