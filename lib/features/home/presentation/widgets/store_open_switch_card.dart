import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart';
import 'package:toukh_provider/domain/entities/provider_profile.dart';
import 'package:toukh_provider/features/auth/cubit/auth_cubit.dart';
import 'package:toukh_provider/features/home/cubit/provider_business_day.dart';
import 'package:toukh_provider/l10n/app_strings.dart';
import 'package:toukh_ui/toukh_ui.dart';

enum StoreStatus { open, emergencyClosed, offHours }

/// The store's state at [now], and when its current opening ends (an
/// instant; null when it never does).
({StoreStatus status, DateTime? until}) storeStatusAt(
  ProviderProfile profile,
  DateTime now,
) {
  final cairo = toukhCairoNow(now);
  final week = toukhWeekFromSchedules(profile.workingHours);
  if (!toukhIsProviderOpenAt(cairo, week)) {
    return (status: StoreStatus.offHours, until: null);
  }
  final closure = profile.emergencyClosure;
  if (closure != null && closure.isActiveAt(now)) {
    return (status: StoreStatus.emergencyClosed, until: closure.until);
  }
  final end = toukhContinuousOpeningEnd(cairo, week);
  return (
    status: StoreStatus.open,
    until: end == null ? null : toukhInstantFromCairo(end),
  );
}

/// The signed-in store's open / closed switch.
class StoreOpenSwitchCard extends StatelessWidget {
  const StoreOpenSwitchCard({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthCubit>().state;
    if (auth is! Authenticated) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.spaceLg),
      child: StoreOpenSwitch(
        profile: auth.profile,
        onChange: ({required closed, until}) => context
            .read<AuthCubit>()
            .setEmergencyClosed(closed: closed, until: until),
      ),
    );
  }
}

/// On by itself during working hours. Turning it off closes the store until
/// the end of the shift; outside working hours it is off and locked.
class StoreOpenSwitch extends StatefulWidget {
  const StoreOpenSwitch({
    super.key,
    required this.profile,
    required this.onChange,
    this.now = DateTime.now,
  });

  final ProviderProfile profile;
  final Future<void> Function({required bool closed, DateTime? until}) onChange;
  final DateTime Function() now;

  @override
  State<StoreOpenSwitch> createState() => _StoreOpenSwitchState();
}

class _StoreOpenSwitchState extends State<StoreOpenSwitch> {
  late final Timer _tick;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Follows the start and end of a shift while the page stays open.
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  Future<bool> _confirmClose() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: CustomText(AppStrings.Home.storeStatusConfirmTitle),
        content: CustomText(AppStrings.Home.storeStatusConfirmBody),
        actions: [
          AppTextButton(
            text: AppStrings.Common.cancel.tr,
            onTap: () => Navigator.pop(ctx, false),
          ),
          AppTextButton(
            text: AppStrings.Home.storeStatusConfirmAction.tr,
            color: AppColors.error,
            onTap: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _set(bool open) async {
    if (_saving) return;
    if (!open && !await _confirmClose()) return;
    if (!mounted) return;
    // The dialog may have stayed open past the end of the shift.
    final current = storeStatusAt(widget.profile, widget.now());
    if (current.status == StoreStatus.offHours) {
      setState(() {});
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onChange(closed: !open, until: open ? null : current.until);
    } catch (_) {
      if (!mounted) return;
      AppSnack.show(
        context,
        message: AppStrings.Home.storeStatusFailed.tr,
        state: AppSnackState.error,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _time(DateTime instant) => MaterialLocalizations.of(
    context,
  ).formatTimeOfDay(TimeOfDay.fromDateTime(toukhCairoNow(instant)));

  @override
  Widget build(BuildContext context) {
    final (:status, :until) = storeStatusAt(widget.profile, widget.now());
    final time = until == null ? null : {'time': _time(until)};
    final (Color tone, IconData icon, String title, String hint) =
        switch (status) {
          StoreStatus.open => (
            AppColors.success,
            PhosphorIconsRegular.storefront,
            AppStrings.Home.storeStatusOpenTitle,
            time == null
                ? AppStrings.Home.storeStatusOpenHint.tr
                : AppStrings.Home.storeStatusOpenUntil.trParams(time),
          ),
          StoreStatus.emergencyClosed => (
            AppColors.error,
            PhosphorIconsRegular.prohibit,
            AppStrings.Home.storeStatusClosedTitle,
            time == null
                ? AppStrings.Home.storeStatusClosedHint.tr
                : AppStrings.Home.storeStatusClosedUntil.trParams(time),
          ),
          StoreStatus.offHours => (
            AppColors.muted(context),
            PhosphorIconsRegular.clock,
            AppStrings.Home.storeStatusOffHoursTitle,
            AppStrings.Home.storeStatusOffHoursHint.tr,
          ),
        };

    return Material(
      color: Theme.of(context).cardColor,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        side: BorderSide(
          color: status == StoreStatus.emergencyClosed
              ? AppColors.error
              : AppColors.borderSubtle,
        ),
      ),
      child: SwitchListTile(
        value: status == StoreStatus.open,
        onChanged: status == StoreStatus.offHours || _saving ? null : _set,
        activeTrackColor: AppColors.success,
        secondary: Container(
          padding: const EdgeInsets.all(AppSizes.spaceSm),
          decoration: BoxDecoration(
            color: AppColors.tint(context, tone),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: tone),
        ),
        title: CustomText(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: status == StoreStatus.offHours ? null : tone,
              ),
        ),
        subtitle: CustomText(
          hint,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.muted(context),
                height: 1.45,
              ),
        ),
      ),
    );
  }
}
