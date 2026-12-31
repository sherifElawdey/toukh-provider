import 'package:cloud_functions/cloud_functions.dart';

/// How the recipient pays for the order itself (the delivery fee is always
/// paid by the store).
enum CourierPaymentMethod {
  /// The courier collects the order price from the recipient.
  cash('cash'),

  /// Already paid to the store: the courier collects nothing.
  prepaid('prepaid'),

  /// The courier pays the store the order price at pickup, then collects it
  /// from the recipient. The order is then theirs: they hand it over with no
  /// code and no distance check.
  courierPaid('courier_paid');

  const CourierPaymentMethod(this.wire);
  final String wire;
}

/// A delivery address picked on the map, or typed by the store and placed
/// with one of the geocoding results, plus the store's notes for it.
class CourierDestination {
  const CourierDestination({
    required this.lat,
    required this.lng,
    required this.formattedAddress,
    this.details = '',
    this.typedAddress,
  });

  final double lat;
  final double lng;

  /// Google's address for the pin (map pick or chosen search result).
  final String formattedAddress;

  /// Building, floor, landmark… typed by the store.
  final String details;

  /// The address as the store typed it; kept on the order as written.
  final String? typedAddress;

  bool get isTyped => typedAddress?.trim().isNotEmpty ?? false;

  CourierDestination copyWith({String? formattedAddress, String? details}) {
    return CourierDestination(
      lat: lat,
      lng: lng,
      formattedAddress: formattedAddress ?? this.formattedAddress,
      details: details ?? this.details,
      typedAddress: typedAddress,
    );
  }

  Map<String, dynamic> toMap() => {
    'lat': lat,
    'lng': lng,
    'formattedAddress': formattedAddress,
    if (details.trim().isNotEmpty) 'details': details.trim(),
    if (isTyped) 'typedAddress': typedAddress!.trim(),
  };
}

/// One Geocoding API match for a typed address.
class GeocodedPlace {
  const GeocodedPlace({
    required this.lat,
    required this.lng,
    required this.label,
  });

  final double lat;
  final double lng;
  final String label;
}

class CourierQuote {
  const CourierQuote({
    required this.deliveryFeeEgp,
    required this.distanceMeters,
  });

  final double deliveryFeeEgp;
  final double distanceMeters;
}

/// "Request a courier to deliver your order" (see `storeCourierOrder.js`).
class StoreCourierRepository {
  StoreCourierRepository(this._functions);

  final FirebaseFunctions _functions;

  /// Candidate locations for an address typed by the store (Google
  /// Geocoding API, Arabic, biased near [nearLat]/[nearLng]).
  Future<List<GeocodedPlace>> geocode(
    String address, {
    double? nearLat,
    double? nearLng,
  }) async {
    final res = await _functions
        .httpsCallable('geocodeAddress')
        .call<Map<String, dynamic>>({
          'address': address.trim(),
          if (nearLat != null && nearLng != null) ...{
            'lat': nearLat,
            'lng': nearLng,
          },
        });
    final raw = res.data['results'];
    final out = <GeocodedPlace>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is! Map) continue;
        final lat = (item['lat'] as num?)?.toDouble();
        final lng = (item['lng'] as num?)?.toDouble();
        final label = '${item['label'] ?? ''}'.trim();
        if (lat == null || lng == null || label.isEmpty) continue;
        out.add(GeocodedPlace(lat: lat, lng: lng, label: label));
      }
    }
    return out;
  }

  /// Havit's fee from the store to [destination]; the store pays it in cash.
  Future<CourierQuote> quote({
    required CourierDestination destination,
    required double orderPriceEgp,
  }) async {
    final res = await _functions
        .httpsCallable('quoteStoreCourierDelivery')
        .call<Map<String, dynamic>>({
          'destination': destination.toMap(),
          'orderPriceEgp': orderPriceEgp,
        });
    final data = res.data;
    double n(Object? v) => (v as num?)?.toDouble() ?? 0;
    return CourierQuote(
      deliveryFeeEgp: n(data['deliveryFeeEgp']),
      distanceMeters: n(data['distanceMeters']),
    );
  }

  /// Starts the courier search (the store pays the fee in cash at pickup).
  /// Returns the new order id.
  Future<String> create({
    required CourierDestination destination,
    required double orderPriceEgp,
    required String recipientPhone,
    CourierPaymentMethod paymentMethod = CourierPaymentMethod.cash,
    String? recipientName,
    String? note,
  }) async {
    final res = await _functions
        .httpsCallable('createStoreCourierOrder')
        .call<Map<String, dynamic>>({
          'destination': destination.toMap(),
          'orderPriceEgp': orderPriceEgp,
          'recipientPhone': recipientPhone.trim(),
          'paymentMethod': paymentMethod.wire,
          if (recipientName != null && recipientName.trim().isNotEmpty)
            'recipientName': recipientName.trim(),
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        });
    return '${res.data['orderId']}';
  }
}
