import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:toukh_provider/l10n/app_strings.dart';
import 'package:toukh_ui/toukh_ui.dart';

bool tripCoordsUsable(double? lat, double? lng) {
  if (lat == null || lng == null) return false;
  if (!lat.isFinite || !lng.isFinite) return false;
  if (lat == 0 && lng == 0) return false;
  return true;
}

/// Opens the trip on a full-screen map with a close button.
Future<void> showTripRouteMapSheet({
  required BuildContext context,
  required double startLat,
  required double startLng,
  required double destinationLat,
  required double destinationLng,
  String? startLabel,
  String? destinationLabel,
  String? destinationVillage,
}) {
  final startTitle = (startLabel ?? '').trim().isNotEmpty
      ? startLabel!.trim()
      : AppStrings.HomeServiceRequests.fieldStartLocation.tr;
  final destTitle = (destinationLabel ?? '').trim().isNotEmpty
      ? destinationLabel!.trim()
      : AppStrings.HomeServiceRequests.fieldDestination.tr;
  final village = destinationVillage?.trim() ?? '';
  return showToukhFullScreenRouteMap(
    context,
    title: AppStrings.HomeServiceRequests.viewRouteOnMap.tr,
    subtitle: destTitle,
    debugScreenName: 'provider_trip_route',
    footer: village.isEmpty
        ? null
        : Align(
            alignment: AlignmentDirectional.centerStart,
            child: ToukhVillageBadge(village: village),
          ),
    stops: [
      ToukhRouteStop(
        id: 'start',
        position: LatLng(startLat, startLng),
        role: ToukhMapPinRole.provider,
        title: startTitle,
        service: ToukhServiceCategory.homeServices,
      ),
      ToukhRouteStop(
        id: 'destination',
        position: LatLng(destinationLat, destinationLng),
        role: ToukhMapPinRole.destination,
        title: destTitle,
        address: village,
      ),
    ],
  );
}
