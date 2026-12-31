import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:toukh_provider/core/banners/provider_banner_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:toukh_ui/toukh_ui.dart';
import 'package:toukh_provider/core/constants/legal_urls.dart';
import 'package:toukh_provider/core/router/app_routes.dart';
import 'package:toukh_provider/core/settings/settings_cubit.dart';
import 'package:toukh_provider/domain/entities/provider_kind.dart';
import 'package:toukh_provider/features/auth/cubit/auth_cubit.dart';
import 'package:toukh_provider/features/drivers/presentation/driver_requests_badge.dart';
import 'package:toukh_provider/features/settings/presentation/widgets/share_profile_sheet.dart';
import 'package:toukh_provider/features/settings/presentation/widgets/brand_info_banner.dart';
import 'package:toukh_provider/features/settings/presentation/widgets/change_password_section.dart';
import 'package:toukh_provider/features/settings/presentation/widgets/language_selection_sheet.dart';
import 'package:toukh_provider/features/settings/presentation/widgets/location_operations_section.dart';
import 'package:toukh_provider/features/settings/presentation/widgets/settings_app_version_footer.dart';
import 'package:toukh_provider/features/settings/presentation/widgets/settings_profile_header_card.dart';
import 'package:toukh_provider/features/settings/presentation/widgets/reputation_stats_section.dart';
import 'package:toukh_provider/features/settings/presentation/widgets/settings_section_title.dart';
import 'package:toukh_provider/features/settings/presentation/widgets/settings_tile.dart';
import 'package:toukh_provider/l10n/app_strings.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _openExternalUrl(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      AppSnack.show(
        context,
        message: AppStrings.Settings.legalLaunchFailed,
        state: AppSnackState.error,
      );
    }
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: CustomText(AppStrings.Settings.deleteAccountTitle),
        content: CustomText(AppStrings.Settings.deleteAccountBody),
        actions: [
          AppTextButton(
            text: AppStrings.Common.cancel,
            onTap: () => Navigator.of(ctx).pop(false),
          ),
          AppTextButton(
            text: AppStrings.Settings.deleteAccountContinue,
            color: AppColors.error,
            onTap: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (go != true || !context.mounted) return;
    await _openExternalUrl(context, LegalUrls.deleteAccount);
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: CustomText(AppStrings.App.logoutConfirmTitle),
        content: CustomText(AppStrings.App.logoutConfirmBody),
        actions: [
          AppTextButton(
            text: AppStrings.Common.cancel,
            onTap: () => Navigator.of(ctx).pop(false),
          ),
          AppFilledButton(
            text: AppStrings.Settings.signOut,
            onTap: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      context.read<AuthCubit>().signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, settings) {
        return BlocBuilder<AuthCubit, AuthState>(
          builder: (context, auth) {
            final content = ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSizes.screenPadding.copyWith(
                top: AppSizes.spaceLg,
                bottom: AppSizes.space2xl,
              ),
              children: [
                const ProviderBannerStrip(
                  placement: ToukhBannerPlacements.settings,
                  padding: EdgeInsets.only(bottom: AppSizes.spaceLg),
                ),
                // Center(
                //   child: ToukhServiceLogo(
                //     size: 64,
                //     borderRadius: BorderRadius.circular(16),
                //   ),
                // ),
                SizedBox(height: AppSizes.spaceLg),
                if (auth is Authenticated) ...[
                  SettingsProfileHeaderCard(
                    profile: auth.profile,
                    onTap: () => context.push(AppRoutes.accountDetails),
                  ),
                  if (auth.profile.brandInfo.isEmpty) ...[
                    SizedBox(height: AppSizes.spaceMd),
                    BrandInfoBanner(
                      onTap: () => context.push(AppRoutes.brandInfo),
                    ),
                  ],
                  SizedBox(height: AppSizes.spaceMd),
                  ReputationMiniCardsRow(
                    blackPointsTotal: auth.profile.blackPointsTotal,
                    commitmentPercent: auth.profile.commitmentPercent,
                    avgAcceptSeconds: auth.profile.avgAcceptSeconds,
                  ),
                  SizedBox(height: AppSizes.spaceXl),
                  LocationOperationsSection(profile: auth.profile),
                  SizedBox(height: AppSizes.spaceLg),
                ],
                // Every provider type gets a public page: share it as a link
                // or QR that opens it in the customer app (or the website).
                if (auth is Authenticated)
                  SettingsTile(
                    icon: PhosphorIconsRegular.shareNetwork,
                    titleKey: AppStrings.Settings.shareProfile,
                    trailing: Icon(
                      ToukhIcons.chevronRight,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.45),
                    ),
                    onTap: () =>
                        showShareProfileSheet(context, profile: auth.profile),
                  ),
                SettingsTile(
                  icon: ToukhIcons.history,
                  titleKey: AppStrings.Settings.ordersHistory,
                  trailing: Icon(
                    ToukhIcons.chevronRight,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.45),
                  ),
                  onTap: () => context.push(AppRoutes.ordersHistory),
                ),
                SettingsTile(
                  icon: ToukhIcons.wallet,
                  titleKey: AppStrings.Settings.wallet,
                  trailing: Icon(
                    ToukhIcons.chevronRight,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.45),
                  ),
                  onTap: () => context.push(AppRoutes.wallet),
                ),
                SettingsTile(
                  icon: PhosphorIconsRegular.chartLine,
                  titleKey: AppStrings.Settings.revenues,
                  trailing: Icon(
                    ToukhIcons.chevronRight,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.45),
                  ),
                  onTap: () => context.push(AppRoutes.revenues),
                ),
                SettingsTile(
                  icon: ToukhIcons.star,
                  titleKey: AppStrings.Settings.reviews,
                  trailing: Icon(
                    ToukhIcons.chevronRight,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.45),
                  ),
                  onTap: () => context.push(AppRoutes.reviews),
                ),
                SettingsTile(
                  icon: PhosphorIconsRegular.headset,
                  titleKey: ToukhSupportChatStrings.technicalSupport,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const ToukhSupportUnreadBadge(),
                      const SizedBox(width: 6),
                      Icon(
                        ToukhIcons.chevronRight,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.45),
                      ),
                    ],
                  ),
                  onTap: () => context.push(AppRoutes.supportChat),
                ),
                SettingsTile(
                  icon: PhosphorIconsRegular.chatCircleText,
                  titleKey: ToukhFeedbackStrings.title,
                  trailing: Icon(
                    ToukhIcons.chevronRight,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.45),
                  ),
                  onTap: () => openFeedbackList(context),
                ),
                if (auth is Authenticated && auth.profile.takesSpecialRequests)
                  SettingsTile(
                    icon: PhosphorIconsRegular.chatCircleText,
                    titleKey: AppStrings.ShopRequests.title,
                    trailing: Icon(
                      ToukhIcons.chevronRight,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.45),
                    ),
                    onTap: () => context.push(AppRoutes.shopRequests),
                  ),
                if (auth is Authenticated &&
                    auth.profile.serviceType == ServiceType.homeService)
                  SettingsTile(
                    icon: ToukhIcons.gallery,
                    titleKey: AppStrings.Settings.gallery,
                    trailing: Icon(
                      ToukhIcons.chevronRight,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.45),
                    ),
                    onTap: () => context.push(AppRoutes.settingsGallery),
                  ),
                if (auth is Authenticated && auth.profile.isPharmacy)
                  SettingsTile(
                    icon: PhosphorIconsRegular.tag,
                    titleKey: ToukhDealStrings.pharmacyOffersTitle,
                    trailing: Icon(
                      ToukhIcons.chevronRight,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.45),
                    ),
                    onTap: () => context.push(AppRoutes.settingsPharmacyOffers),
                  ),
                if (auth is Authenticated && auth.profile.isPharmacy)
                  SettingsTile(
                    icon: ToukhIcons.gallery,
                    titleKey: AppStrings.Settings.pharmacyGalleryEntry,
                    trailing: Icon(
                      ToukhIcons.chevronRight,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.45),
                    ),
                    onTap: () => context.push(AppRoutes.settingsPharmacyGallery),
                  ),
                // Any store can link its own couriers; home services can't.
                if (auth is Authenticated &&
                    auth.profile.serviceType != ServiceType.homeService)
                  SettingsTile(
                    icon: ToukhIcons.delivery,
                    titleKey: AppStrings.Settings.manageDrivers,
                    trailing: DriverRequestsBadge(
                      providerId: auth.user.uid,
                      child: Icon(
                        ToukhIcons.chevronRight,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.45),
                      ),
                    ),
                    onTap: () => context.push(AppRoutes.manageDrivers),
                  ),
                SizedBox(height: AppSizes.spaceLg),
                if (auth is Authenticated) ...[
                  SettingsSectionTitle(labelKey: AppStrings.Settings.alerts),
                  SizedBox(height: AppSizes.spaceSm),
                  ToukhHighPriorityAlertTile(
                    profileRef: FirebaseFirestore.instance
                        .collection(ToukhFirestoreCollections.providers)
                        .doc(
                          auth.profile.uid.trim().isNotEmpty
                              ? auth.profile.uid
                              : auth.user.uid,
                        ),
                    titleKey: AppStrings.Settings.highPriorityAlerts,
                    subtitleKey: AppStrings.Settings.highPriorityAlertsHint,
                    batteryHintKey: AppStrings.Settings.batteryHint,
                    batteryActionKey: AppStrings.Settings.batteryAction,
                    // On unless the store switches it off (server default).
                    defaultEnabled: true,
                  ),
                  SizedBox(height: AppSizes.spaceXl),
                  const ChangePasswordSection(),
                  SizedBox(height: AppSizes.spaceXl),
                ],
                SettingsSectionTitle(labelKey: AppStrings.Settings.appearance),
                SizedBox(height: AppSizes.spaceSm),
                ToukhSettingsThemeTile(
                  title: CustomText(AppStrings.Settings.themeMode),
                  value: settings.themeMode,
                  onChanged: context.read<SettingsCubit>().setThemeMode,
                ),
                SizedBox(height: AppSizes.spaceXl),
                SettingsSectionTitle(labelKey: AppStrings.Settings.language),
                SizedBox(height: AppSizes.spaceSm),
                SettingsTile(
                  icon: ToukhIcons.language,
                  titleKey: AppStrings.Settings.language,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        settings.locale.languageCode == 'ar' ? '🇪🇬' : '🇬🇧',
                        style: const TextStyle(fontSize: 20),
                      ),
                      SizedBox(width: AppSizes.spaceXs),
                      CustomText(
                        settings.locale.languageCode == 'ar'
                            ? AppStrings.Common.arabic
                            : AppStrings.Common.english,
                        style: TextStyle(
                          fontSize: AppSizes.fontBody,
                          fontWeight: FontWeight.w500,
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.65),
                        ),
                      ),
                      SizedBox(width: AppSizes.spaceXs),
                      Icon(
                        ToukhIcons.chevronDown,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.65),
                      ),
                    ],
                  ),
                  onTap: () =>
                      showLanguageSelectionSheet(context, settings: settings),
                ),
                SizedBox(height: AppSizes.spaceXl),
                SettingsSectionTitle(labelKey: AppStrings.Settings.aboutApp),
                SizedBox(height: AppSizes.spaceSm),
                SettingsTile(
                  icon: ToukhIcons.info,
                  titleKey: AppStrings.Settings.aboutApp,
                  trailing: Icon(
                    ToukhIcons.chevronRight,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.45),
                  ),
                  onTap: () => context.push(AppRoutes.aboutApp),
                ),
                SizedBox(height: AppSizes.spaceXl),
                SettingsSectionTitle(labelKey: AppStrings.Settings.legal),
                SizedBox(height: AppSizes.spaceSm),
                SettingsTile(
                  icon: ToukhIcons.document,
                  titleKey: AppStrings.Settings.termsAndConditions,
                  trailing: Icon(
                    ToukhIcons.chevronRight,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.45),
                  ),
                  onTap: () => context.push(AppRoutes.legalTerms),
                ),
                SettingsTile(
                  icon: ToukhIcons.privacy,
                  titleKey: AppStrings.Settings.privacyPolicy,
                  trailing: Icon(
                    ToukhIcons.chevronRight,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.45),
                  ),
                  onTap: () => context.push(AppRoutes.legalPrivacy),
                ),
                SettingsTile(
                  icon: ToukhIcons.info,
                  titleKey: AppStrings.Settings.support,
                  trailing: Icon(
                    ToukhIcons.chevronRight,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.45),
                  ),
                  onTap: () => _openExternalUrl(context, LegalUrls.support),
                ),
                SettingsTile(
                  icon: ToukhIcons.article,
                  titleKey: AppStrings.Settings.declaration,
                  trailing: Icon(
                    ToukhIcons.chevronRight,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.45),
                  ),
                  onTap: () => context.push(AppRoutes.legalDeclaration),
                ),
                SizedBox(height: AppSizes.spaceLg),
                SettingsTile(
                  icon: ToukhIcons.delete,
                  iconColor: AppColors.error,
                  titleKey: AppStrings.Settings.deleteAccount,
                  onTap: () => _confirmDeleteAccount(context),
                ),
                SizedBox(height: AppSizes.spaceXl),
                Center(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                    onTap: () => _confirmSignOut(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.spaceLg,
                        vertical: AppSizes.spaceSm,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            ToukhIcons.logout,
                            color: AppColors.error,
                            size: AppSizes.iconLg,
                          ),
                          SizedBox(width: AppSizes.spaceSm),
                          CustomText(
                            AppStrings.Settings.signOut,
                            style: TextStyle(
                              color: AppColors.error,
                              fontSize: AppSizes.fontTitle,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const Center(child: SettingsAppVersionFooter()),
              ],
            );
            return ToukhRefresh(
              onRefresh: context.read<AuthCubit>().refreshProfile,
              child: content,
            );
          },
        );
      },
    );
  }
}
