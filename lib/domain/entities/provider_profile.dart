import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:toukh_provider/domain/entities/block_info.dart';
import 'package:toukh_provider/domain/entities/brand_info.dart';
import 'package:toukh_provider/domain/entities/delivery_config.dart';
import 'package:toukh_provider/domain/entities/menu_item.dart';
import 'package:toukh_provider/domain/entities/pre_service_question.dart';
import 'package:toukh_provider/domain/entities/provider_account_status.dart';
import 'package:toukh_provider/domain/entities/provider_kind.dart';
import 'package:toukh_provider/domain/entities/shop_category.dart';
import 'package:toukh_provider/domain/entities/working_hours.dart';
import 'package:toukh_ui/toukh_ui.dart';

class ProviderProfile extends Equatable {
  const ProviderProfile({
    required this.uid,
    required this.phone,
    required this.email,
    required this.password,
    required this.phoneVerified,
    required this.serviceType,
    this.shopCategory,
    this.serviceCategoryId,
    this.serviceCategoryTitle,
    this.otherShopCategoryId,
    this.otherShopTypeIds = const [],
    this.orderMode = ProviderOrderMode.menu,
    this.slug,
    required this.name,
    this.description,
    this.brandImageUrl,
    this.idFrontUrl,
    this.idBackUrl,
    this.lat,
    this.lng,
    this.address,
    this.city,
    this.serviceAreaId,
    this.workingHours = const {},
    this.emergencyClosure,
    this.deliveryConfig,
    this.supportPhone,

    /// Prep time for restaurants (minutes), independent of delivery toggle.
    this.avgPrepMinutes,
    this.cuisineTags = const [],
    this.menuItems,
    this.portfolioImageUrls,
    this.preServiceQuestions = const [],
    required this.status,
    this.blockInfo,
    this.b2FileIds = const {},
    this.registrationExtrasComplete = false,
    this.brandInfo = const BrandInfo(),
    this.fcmTokens = const [],
    this.walletBalanceEgp,
    this.walletPendingEgp,
    this.blackPointsTotal = 0,
    this.commitmentPercent,
    this.avgAcceptSeconds,
    required this.createdAt,
    required this.updatedAt,
  });

  final String uid;
  final String phone;
  final String email;
  final String password;
  final bool phoneVerified;
  final ServiceType serviceType;
  final ShopCategory? shopCategory;
  final String? serviceCategoryId;
  final String? serviceCategoryTitle;

  /// Other shops only: main category and shop types (`shopCategories`).
  final String? otherShopCategoryId;
  final List<String> otherShopTypeIds;

  /// Other shops only: menu, or custom requests answered with a price.
  final ProviderOrderMode orderMode;

  /// Public website slug (`/{locale}/{kind}/{slug}`); set by the landing site.
  final String? slug;

  final String name;
  final String? description;
  final String? brandImageUrl;
  final String? idFrontUrl;
  final String? idBackUrl;

  final double? lat;
  final double? lng;
  final String? address;
  final String? city;
  final String? serviceAreaId;

  final Map<Weekday, DaySchedule> workingHours;

  /// Set while the store closed itself during working hours. Written only by
  /// [ProviderProfileRepository.setEmergencyClosed], never by [toFirestore].
  final ToukhEmergencyClosure? emergencyClosure;
  final DeliveryConfig? deliveryConfig;

  /// Support / delivery number shown with every order (customers, couriers,
  /// admins). Null: orders show [phone] instead.
  final String? supportPhone;
  final int? avgPrepMinutes;

  /// Restaurant cuisine taxonomy wire ids (see [RestaurantCuisineTaxonomy]).
  final List<String> cuisineTags;

  final List<MenuItemEntity>? menuItems;
  final List<String>? portfolioImageUrls;

  /// Home-service only: questions asked before a client request (max 3).
  final List<PreServiceQuestion> preServiceQuestions;

  final ProviderAccountStatus status;
  final BlockInfo? blockInfo;
  final Map<String, String> b2FileIds;

  /// True after post-OTP menu or portfolio was saved.
  final bool registrationExtrasComplete;

  final BrandInfo brandInfo;

  final List<String> fcmTokens;

  /// Settled balance shown on provider dashboard (EGP).
  final double? walletBalanceEgp;

  /// Optional pending payouts (EGP).
  final double? walletPendingEgp;

  final int blackPointsTotal;
  final int? commitmentPercent;
  final double? avgAcceptSeconds;

  final DateTime createdAt;
  final DateTime updatedAt;

  ProviderProfile copyWith({
    String? uid,
    String? phone,
    String? email,
    String? password,
    bool? phoneVerified,
    ServiceType? serviceType,
    ShopCategory? shopCategory,
    String? serviceCategoryId,
    String? serviceCategoryTitle,
    String? otherShopCategoryId,
    List<String>? otherShopTypeIds,
    ProviderOrderMode? orderMode,
    String? slug,
    String? name,
    String? description,
    String? brandImageUrl,
    String? idFrontUrl,
    String? idBackUrl,
    double? lat,
    double? lng,
    String? address,
    String? city,
    String? serviceAreaId,
    Map<Weekday, DaySchedule>? workingHours,
    DeliveryConfig? deliveryConfig,
    String? supportPhone,
    bool clearSupportPhone = false,
    int? avgPrepMinutes,
    List<String>? cuisineTags,
    List<MenuItemEntity>? menuItems,
    List<String>? portfolioImageUrls,
    List<PreServiceQuestion>? preServiceQuestions,
    ProviderAccountStatus? status,
    BlockInfo? blockInfo,
    Map<String, String>? b2FileIds,
    bool? registrationExtrasComplete,
    BrandInfo? brandInfo,
    List<String>? fcmTokens,
    double? walletBalanceEgp,
    double? walletPendingEgp,
    int? blackPointsTotal,
    int? commitmentPercent,
    double? avgAcceptSeconds,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ProviderProfile(
      uid: uid ?? this.uid,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      password: password ?? this.password,
      phoneVerified: phoneVerified ?? this.phoneVerified,
      serviceType: serviceType ?? this.serviceType,
      shopCategory: shopCategory ?? this.shopCategory,
      serviceCategoryId: serviceCategoryId ?? this.serviceCategoryId,
      serviceCategoryTitle: serviceCategoryTitle ?? this.serviceCategoryTitle,
      otherShopCategoryId: otherShopCategoryId ?? this.otherShopCategoryId,
      otherShopTypeIds: otherShopTypeIds ?? this.otherShopTypeIds,
      orderMode: orderMode ?? this.orderMode,
      slug: slug ?? this.slug,
      name: name ?? this.name,
      description: description ?? this.description,
      brandImageUrl: brandImageUrl ?? this.brandImageUrl,
      idFrontUrl: idFrontUrl ?? this.idFrontUrl,
      idBackUrl: idBackUrl ?? this.idBackUrl,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      address: address ?? this.address,
      city: city ?? this.city,
      serviceAreaId: serviceAreaId ?? this.serviceAreaId,
      workingHours: workingHours ?? this.workingHours,
      emergencyClosure: emergencyClosure,
      deliveryConfig: deliveryConfig ?? this.deliveryConfig,
      supportPhone:
          clearSupportPhone ? null : (supportPhone ?? this.supportPhone),
      avgPrepMinutes: avgPrepMinutes ?? this.avgPrepMinutes,
      cuisineTags: cuisineTags ?? this.cuisineTags,
      menuItems: menuItems ?? this.menuItems,
      portfolioImageUrls: portfolioImageUrls ?? this.portfolioImageUrls,
      preServiceQuestions: preServiceQuestions ?? this.preServiceQuestions,
      status: status ?? this.status,
      blockInfo: blockInfo ?? this.blockInfo,
      b2FileIds: b2FileIds ?? this.b2FileIds,
      registrationExtrasComplete:
          registrationExtrasComplete ?? this.registrationExtrasComplete,
      brandInfo: brandInfo ?? this.brandInfo,
      fcmTokens: fcmTokens ?? this.fcmTokens,
      walletBalanceEgp: walletBalanceEgp ?? this.walletBalanceEgp,
      walletPendingEgp: walletPendingEgp ?? this.walletPendingEgp,
      blackPointsTotal: blackPointsTotal ?? this.blackPointsTotal,
      commitmentPercent: commitmentPercent ?? this.commitmentPercent,
      avgAcceptSeconds: avgAcceptSeconds ?? this.avgAcceptSeconds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toFirestore() {
    final wh = <String, dynamic>{};
    for (final e in workingHours.entries) {
      wh[e.key.wireValue] = e.value.toMap();
    }
    return {
      'phone': phone,
      'email': email,
      // Also mirrored by the server on sign-in / password change
      // (functions/accounts/accountPasswords.js).
      if (password.isNotEmpty) 'password': password,
      'phoneVerified': phoneVerified,
      'serviceType': serviceType.wireValue,
      if (shopCategory != null) 'shopCategory': shopCategory!.wireValue,
      if (serviceCategoryId != null) 'serviceCategoryId': serviceCategoryId,
      if (serviceCategoryTitle != null)
        'serviceCategoryTitle': serviceCategoryTitle,
      if (serviceType == ServiceType.otherShops) ...{
        if (otherShopCategoryId != null) 'otherShopCategoryId': otherShopCategoryId,
        'otherShopTypeIds': otherShopTypeIds,
        'orderMode': orderMode.wire,
      },
      'name': name,
      if (description != null) 'description': description,
      if (brandImageUrl != null) 'brandImageUrl': brandImageUrl,
      if (idFrontUrl != null) 'idFrontUrl': idFrontUrl,
      if (idBackUrl != null) 'idBackUrl': idBackUrl,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (address != null) 'address': address,
      if (city != null && city!.trim().isNotEmpty) 'city': city,
      if (serviceAreaId != null && serviceAreaId!.trim().isNotEmpty)
        'serviceAreaId': serviceAreaId,
      'workingHours': wh,
      if (deliveryConfig != null)
        'deliveryConfig': deliveryConfig!.toFirestore(),
      // Saved even when cleared, so orders fall back to the main phone.
      'supportPhone': (supportPhone?.trim().isEmpty ?? true) ? null : supportPhone!.trim(),
      if (avgPrepMinutes != null) 'avgPrepMinutes': avgPrepMinutes,
      'cuisineTags': cuisineTags,
      // Menu items live under providers/{id}/Menu/{category}/items/{itemId}.
      if (portfolioImageUrls != null) 'portfolioImageUrls': portfolioImageUrls,
      'preServiceQuestions': preServiceQuestions.map((q) => q.toMap()).toList(),
      'status': status.wireValue,
      if (blockInfo != null) 'blockInfo': blockInfo!.toFirestore(),
      if (b2FileIds.isNotEmpty) 'b2FileIds': b2FileIds,
      'registrationExtrasComplete': registrationExtrasComplete,
      'brandInfo': brandInfo.toFirestore(),
      if (fcmTokens.isNotEmpty) 'fcmTokens': fcmTokens,
      // 'providerId': uid,
      'id': uid,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  static ProviderProfile fromFirestore(String? uid, Map<String, dynamic> data) {
    final whRaw = data['workingHours'] as Map<String, dynamic>? ?? {};
    final wh = <Weekday, DaySchedule>{};
    for (final e in whRaw.entries) {
      final day = Weekday.tryParse(e.key);
      if (day != null) {
        wh[day] = DaySchedule.fromMap(
          Map<String, dynamic>.from(e.value as Map),
        );
      }
    }

    List<MenuItemEntity>? menuItems;
    final mi = data['menuItems'] as List<dynamic>?;
    if (mi != null) {
      menuItems = mi
          .map(
            (e) => MenuItemEntity.fromFirestore(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
    }

    final createdAt =
        ToukhFirestoreTimestamps.toDateTime(data['createdAt']) ??
        DateTime.now();
    final updatedAt =
        ToukhFirestoreTimestamps.toDateTime(data['updatedAt']) ?? createdAt;

    return ProviderProfile(
      uid: uid ?? data['id'] as String? ?? data['providerId'] as String? ?? '',

      avgPrepMinutes: data['avgPrepMinutes'] as int?,
      cuisineTags: RestaurantCuisineTaxonomy.sanitize(
        (data['cuisineTags'] as List<dynamic>?)?.map((e) => '$e'),
      ),
      phone: data['phone'] as String? ?? '',
      email: data['email'] as String? ?? '',
      password: data['password'] as String? ?? '',
      phoneVerified: data['phoneVerified'] as bool? ?? false,
      serviceType:
          ServiceType.tryParse(
            (data['serviceType'] as String?) ?? (data['kind'] as String?),
          ) ??
          ServiceType.restaurant,
      shopCategory: ShopCategory.tryParse(data['shopCategory'] as String?),
      serviceCategoryId: data['serviceCategoryId'] as String?,
      serviceCategoryTitle: data['serviceCategoryTitle'] as String?,
      otherShopCategoryId: data['otherShopCategoryId'] as String?,
      otherShopTypeIds: [
        for (final t in (data['otherShopTypeIds'] as List<dynamic>? ?? const []))
          if ('$t'.trim().isNotEmpty) '$t',
      ],
      orderMode: ProviderOrderMode.fromWire(data['orderMode'] as String?),
      slug: (data['slug'] as String?)?.trim().isNotEmpty == true
          ? (data['slug'] as String).trim()
          : null,
      name: data['name'] as String? ?? '',
      description: data['description'] as String?,
      brandImageUrl: data['brandImageUrl'] as String?,
      idFrontUrl: data['idFrontUrl'] as String?,
      idBackUrl: data['idBackUrl'] as String?,
      lat: (data['lat'] as num?)?.toDouble(),
      lng: (data['lng'] as num?)?.toDouble(),
      address:
          data['formattedAddress'] as String? ?? data['address'] as String?,
      city: (data['city'] as String?)?.trim().isNotEmpty == true
          ? (data['city'] as String).trim()
          : null,
      serviceAreaId:
          (data['serviceAreaId'] as String?)?.trim().isNotEmpty == true
          ? (data['serviceAreaId'] as String).trim()
          : null,
      workingHours: wh,
      emergencyClosure: ToukhEmergencyClosure.fromRaw(
        data[toukhEmergencyClosureField],
      ),
      deliveryConfig: DeliveryConfig.fromFirestore(
        data['deliveryConfig'] as Map<String, dynamic>?,
      ),
      supportPhone: (data['supportPhone'] as String?)?.trim().isNotEmpty == true
          ? (data['supportPhone'] as String).trim()
          : null,
      menuItems: menuItems,
      portfolioImageUrls: (data['portfolioImageUrls'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      preServiceQuestions: PreServiceQuestion.listFromFirestore(
        data['preServiceQuestions'],
      ),
      status:
          ProviderAccountStatus.tryParse(data['status'] as String?) ??
          ProviderAccountStatus.pending,
      blockInfo: BlockInfo.fromFirestore(
        data['blockInfo'] as Map<String, dynamic>?,
      ),
      b2FileIds: Map<String, String>.from(
        (data['b2FileIds'] as Map?)?.cast<String, String>() ?? {},
      ),
      registrationExtrasComplete:
          data['registrationExtrasComplete'] as bool? ?? false,
      brandInfo: BrandInfo.fromFirestore(data['brandInfo']),
      fcmTokens:
          (data['fcmTokens'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      walletBalanceEgp: (data['walletBalanceEgp'] as num?)?.toDouble(),
      walletPendingEgp: (data['walletPendingEgp'] as num?)?.toDouble(),
      blackPointsTotal: (data['blackPointsTotal'] as num?)?.toInt() ?? 0,
      commitmentPercent: data['commitmentPercent'] is num
          ? (data['commitmentPercent'] as num).round()
          : null,
      avgAcceptSeconds: (data['avgAcceptSeconds'] as num?)?.toDouble(),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  bool get isRestaurantShop =>
      serviceType == ServiceType.restaurant &&
      shopCategory == ShopCategory.restaurant;

  /// Fruit & vegetable shops: build their menu from the admin grocery catalog
  /// (supermarkets too, next to their packaged catalog).
  bool get usesGroceryCatalog =>
      serviceType == ServiceType.grocery ||
      shopCategory == ShopCategory.fruitVeg ||
      serviceType == ServiceType.supermarket ||
      shopCategory == ShopCategory.supermarket;

  /// Supermarkets and meat & frozen shops: pick from the admin supermarket
  /// (packaged) catalog.
  bool get usesSupermarketCatalog =>
      serviceType == ServiceType.supermarket ||
      shopCategory == ShopCategory.supermarket ||
      serviceType == ServiceType.meatFrozen ||
      shopCategory == ShopCategory.meatFrozen;

  /// Cleaning-supplies shops: pick from the admin cleaning catalog.
  bool get usesCleaningCatalog =>
      serviceType == ServiceType.cleaning ||
      shopCategory == ShopCategory.cleaning;

  /// The two shelf categories that work like a supermarket.
  bool get isSupermarketLike =>
      serviceType == ServiceType.meatFrozen ||
      serviceType == ServiceType.cleaning ||
      shopCategory == ShopCategory.meatFrozen ||
      shopCategory == ShopCategory.cleaning;

  /// Other shops in menu mode (request-based ones answer custom requests).
  bool get isMenuOtherShop =>
      serviceType == ServiceType.otherShops &&
      orderMode == ProviderOrderMode.menu;

  /// Shops that sell from a menu instead of showing a gallery.
  bool get hasMenu =>
      isRestaurantShop || usesGroceryCatalog || isSupermarketLike || isMenuOtherShop;

  /// Supermarket catalog aisles this shop picks from (null = all of them).
  /// Meat & frozen shops (the neighbourhood "تلاجة") also sell cheese, dairy,
  /// sauces, pickles, spreads and baked goods, so they get every food aisle.
  Set<SupermarketAisle>? get catalogAisles {
    if (serviceType == ServiceType.meatFrozen || shopCategory == ShopCategory.meatFrozen) {
      return {
        SupermarketAisle.meat,
        SupermarketAisle.frozen,
        SupermarketAisle.cheese,
        SupermarketAisle.dairy,
        SupermarketAisle.canned,
        SupermarketAisle.snacks,
        SupermarketAisle.grains,
        SupermarketAisle.bakery,
        SupermarketAisle.oil,
      };
    }
    return null;
  }

  bool get isPharmacy =>
      serviceType == ServiceType.pharmacy ||
      shopCategory == ShopCategory.pharmacy;

  /// Customers can send a special request (a list to price) to every shop
  /// but restaurants and pharmacies, next to its menu (as the server checks).
  bool get takesSpecialRequests =>
      serviceType != ServiceType.homeService &&
      serviceType != ServiceType.restaurant &&
      !isRestaurantShop &&
      !isPharmacy;

  /// Display label for verification screens (matches delivery `DriverProfile`).
  String get displayName => name;

  @override
  List<Object?> get props => [
    uid,
    phone,
    email,
    password,
    phoneVerified,
    serviceType,
    shopCategory,
    serviceCategoryId,
    serviceCategoryTitle,
    otherShopCategoryId,
    otherShopTypeIds,
    orderMode,
    slug,
    name,
    description,
    brandImageUrl,
    idFrontUrl,
    idBackUrl,
    lat,
    lng,
    address,
    city,
    serviceAreaId,
    workingHours,
    emergencyClosure,
    deliveryConfig,
    supportPhone,
    avgPrepMinutes,
    cuisineTags,
    menuItems,
    portfolioImageUrls,
    preServiceQuestions,
    status,
    registrationExtrasComplete,
    brandInfo,
    walletBalanceEgp,
    walletPendingEgp,
    blackPointsTotal,
    commitmentPercent,
    avgAcceptSeconds,
  ];
}
