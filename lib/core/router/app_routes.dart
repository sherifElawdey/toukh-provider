abstract final class AppRoutes {
  AppRoutes._();

  static const welcome = '/welcome';
  static const splash = '/splash';
  static const appUpdate = '/app-update';
  static const login = '/login';

  static const registerKind = '/register/kind';
  static const registerCategory = '/register/category';
  static const registerPreServiceQuestions = '/register/pre-service-questions';
  static const registerCredentials = '/register/credentials';
  static const registerProfile = '/register/profile';
  static const registerMap = '/register/map';
  static const registerHours = '/register/hours';
  static const registerDelivery = '/register/delivery';
  static const registerCuisine = '/register/cuisine';
  static const registerReview = '/register/review';

  /// Delivery company sign-up (form → map → review).
  static const registerCompany = '/register/company';
  static const registerCompanyMap = '/register/company/map';
  static const registerCompanyReview = '/register/company/review';

  static const requestSubmitted = '/request-submitted';
  static const forgotPassword = '/forgot-password';
  static const verifyOtp = '/verify-otp';
  static const resetPassword = '/reset-password';

  static const accountBlocked = '/account/blocked';
  static const accountUnverified = '/account/unverified';
  static const accountVerifyPhone = '/account/verify-phone';
  static const profilePending = '/account/profile-pending';

  static const postLoginStatus = '/post-login-status';

  static const permissions = '/permissions';

  static const registrationMenu = '/registration/menu';
  static const registrationPortfolio = '/registration/portfolio';
  static const pendingApproval = '/pending-approval';

  static const home = '/home';
  static const orders = '/orders';
  static const ordersHistory = '/orders-history';

  static String homeServiceRequestDetailPath(String requestId) =>
      '/home-service-request/$requestId';

  static String orderDetailPath(String orderId) => '$orders/$orderId';
  static const menu = '/menu';
  static const settings = '/settings';
  static const notifications = '/notifications';
  static const shopRequests = '/shop-requests';
  static const requestCourier = '/request-courier';

  static const legalTerms = '/legal/terms';
  static const legalPrivacy = '/legal/privacy';
  static const legalDeclaration = '/legal/declaration';

  static const accountDetails = '/settings/account';
  static const brandInfo = '/settings/brand';
  static const settingsGallery = '/settings/gallery';
  static const settingsPharmacyGallery = '/settings/pharmacy-gallery';
  static const settingsPharmacyOffers = '/settings/pharmacy-offers';
  static const aboutApp = '/settings/about';

  /// Technical Support chat with the Havit team.
  static const supportChat = '/settings/support';

  static const wallet = '/wallet';
  static const revenues = '/revenues';
  static const walletTransactions = '/wallet-transactions';
  static const reviews = '/reviews';
  static const manageDrivers = '/manage-drivers';

  /// Delivery companies use the same shell as shops: [home], [orders],
  /// [menu] (couriers) and [settings] (profile), plus these pages.
  static const companyStatus = '/company-status';
  static const companyAccount = '/company/account';
  static const companyEarnings = '/company/earnings';
  static const companyCouriersRequests = '$menu?tab=requests';
  static String companyCourierPath(String driverId) =>
      '/company/courier/$driverId';

  /// Routes an active delivery company may open.
  static bool isCompanyPath(String matchedLocation) =>
      matchedLocation == home ||
      matchedLocation == orders ||
      matchedLocation == menu ||
      matchedLocation == settings ||
      matchedLocation == aboutApp ||
      matchedLocation == supportChat ||
      matchedLocation == notifications ||
      matchedLocation.startsWith('/legal/') ||
      matchedLocation.startsWith('/company/');

  /// Registration wizard (before Firebase user exists).
  static const Set<String> registerWizardPaths = {
    registerKind,
    registerCategory,
    registerPreServiceQuestions,
    registerCredentials,
    registerProfile,
    registerMap,
    registerHours,
    registerDelivery,
    registerCuisine,
    registerReview,
    registerCompany,
    registerCompanyMap,
    registerCompanyReview,
  };

  static bool isShellPathOrSubroute(String matchedLocation) {
    if (matchedLocation.startsWith('/legal/')) return true;
    if (matchedLocation == notifications ||
        matchedLocation.startsWith('$notifications/')) {
      return true;
    }
    if (matchedLocation == wallet ||
        matchedLocation == revenues ||
        matchedLocation == walletTransactions ||
        matchedLocation == reviews ||
        matchedLocation == manageDrivers ||
        matchedLocation == requestCourier ||
        matchedLocation == ordersHistory ||
        matchedLocation == settingsGallery ||
        matchedLocation == settingsPharmacyGallery ||
        matchedLocation.startsWith('/home-service-request/')) {
      return true;
    }
    for (final p in shellPaths) {
      if (matchedLocation == p || matchedLocation.startsWith('$p/')) {
        return true;
      }
    }
    return false;
  }

  static const Set<String> authFlowPaths = {
    login,
    requestSubmitted,
    forgotPassword,
    verifyOtp,
    resetPassword,
    postLoginStatus,
    accountVerifyPhone,
  };

  static const Set<String> shellPaths = {home, orders, menu, settings};
}
