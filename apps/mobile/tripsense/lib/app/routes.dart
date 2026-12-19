/// Single source of truth for route paths.
abstract final class Routes {
  static const splash = '/';
  static const login = '/login';
  static const loginPassword = '/login/password';
  static const register = '/register';
  static const registerPassword = '/register/password';
  static const verifyEmail = '/verify-email';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';
  static const resetNewPassword = '/reset-password/new';
  static const onboarding = '/onboarding';

  static const explore = '/explore';
  static const chat = '/chat';
  static const trips = '/trips';
  static const aiPlanner = '/ai-planner';
  static const saved = '/saved';
  static const community = '/community';
  static const profile = '/profile';
  static const profileEdit = '/profile/edit';
  static const settings = '/settings';
  static const support = '/support';
  static const collections = '/collections';
  static const collectionDetailPattern = '/collections/:id';
  static const placePattern = '/places/:id';
  static const tripNew = '/trips/new';
  static const calendar = '/trips/calendar';
  static const chatNew = '/chat/new';
  static const chatBlocked = '/chat/blocked';
  static const chatThreadPattern = '/chat/:id';
  static const notifications = '/notifications';
  static const tripJoin = '/trips/join';
  static const tripPattern = '/trips/:id';
  static const tokenParam = 'token';

  static String collectionDetail(String id) =>
      '/collections/${Uri.encodeComponent(id)}';

  static String chatThread(String id) => '/chat/${Uri.encodeComponent(id)}';

  static String trip(String id) => '/trips/${Uri.encodeComponent(id)}';

  static String place(String id) => '/places/${Uri.encodeComponent(id)}';

  // Community.
  static const communityCompose = '/community/new';
  static const tripToolsPattern = '/trips/:id/tools';
  static const tripBudgetPattern = '/trips/:id/budget';
  static const tripLivePattern = '/trips/:id/live';
  static const tripExpensesPattern = '/trips/:id/expenses';
  static String tripExpenses(String id) =>
      '/trips/${Uri.encodeComponent(id)}/expenses';
  static String tripLive(String id) => '/trips/${Uri.encodeComponent(id)}/live';
  static String tripBudget(String id) =>
      '/trips/${Uri.encodeComponent(id)}/budget';
  static String tripTools(String id) =>
      '/trips/${Uri.encodeComponent(id)}/tools';
  static const communitySaved = '/community/saved';
  static const communityPostPattern = '/community/posts/:id';
  static const communityUserPattern = '/community/users/:id';

  // Reservations & services.
  static const reservations = '/reservations';
  static const hotels = '/hotels';
  static const hotelBookingPattern = '/hotel-bookings/:id';
  static const restaurants = '/restaurants';
  static const restaurantPattern = '/restaurants/:id';
  static const guides = '/guides';
  static const guidePattern = '/guides/:id';
  static const guideInquiries = '/guide-inquiries';
  static const guideInquiryPattern = '/guide-inquiries/:id';
  static const rentals = '/rentals';
  static const supportCases = '/support/cases';

  static String _id(String base, String id) =>
      '$base/${Uri.encodeComponent(id)}';
  static String communityPost(String id) => _id('/community/posts', id);
  static String communityUser(String id) => _id('/community/users', id);
  static String hotelBooking(String id) => _id('/hotel-bookings', id);
  static String restaurant(String id) => _id('/restaurants', id);
  static String guide(String id) => _id('/guides', id);
  static String guideInquiry(String id) => _id('/guide-inquiries', id);

  static const emailParam = 'email';

  static String withEmail(String path, String email) =>
      Uri(path: path, queryParameters: {emailParam: email}).toString();

  /// Routes reachable without a session.
  static const publicPaths = {
    splash,
    login,
    loginPassword,
    register,
    registerPassword,
    verifyEmail,
    forgotPassword,
    resetPassword,
    resetNewPassword,
  };
}
