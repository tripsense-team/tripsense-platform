import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/analytics/analytics_service.dart';
import '../core/ui/app_icons.dart';
import '../core/ui/page_header.dart';
import '../core/ui/safe_pop.dart';
import '../core/ui/state_views.dart';
import '../features/auth/presentation/forgot_password_screen.dart';
import '../features/auth/presentation/login_password_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_password_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/auth/presentation/reset_new_password_screen.dart';
import '../features/auth/presentation/reset_password_screen.dart';
import '../features/auth/presentation/session_controller.dart';
import '../features/auth/presentation/verify_email_screen.dart';
import '../features/calendar/presentation/calendar_screen.dart';
import '../features/chat/presentation/chat_people_screens.dart';
import '../features/chat/presentation/chat_thread_screen.dart';
import '../features/chat/presentation/conversations_screen.dart';
import '../features/collections/presentation/saved_screen.dart';
import '../features/community/domain/community.dart';
import '../features/community/presentation/community_screen.dart';
import '../features/community/presentation/community_user_screen.dart';
import '../features/community/presentation/compose_post_screen.dart';
import '../features/community/presentation/post_detail_screen.dart';
import '../features/community/presentation/saved_posts_screen.dart';
import '../features/expenses/presentation/trip_expenses_screen.dart';
import '../features/live_location/presentation/live_location_screen.dart';
import '../features/notifications/presentation/notifications_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/places/domain/place.dart';
import '../features/places/presentation/explore_screen.dart';
import '../features/places/presentation/place_detail_screen.dart';
import '../features/planner/presentation/planner_screen.dart';
import '../features/profile/presentation/edit_profile_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/reservations/presentation/guides_screen.dart';
import '../features/reservations/presentation/hotel_booking_screen.dart';
import '../features/reservations/presentation/hotels_screen.dart';
import '../features/reservations/presentation/rentals_screen.dart';
import '../features/reservations/presentation/reservations_hub_screen.dart';
import '../features/reservations/presentation/restaurants_screen.dart';
import '../features/reservations/presentation/support_cases_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/settings/presentation/support_screen.dart';
import '../features/shell/main_shell.dart';
import '../features/startup/presentation/intro_controller.dart';
import '../features/startup/presentation/splash_screen.dart';
import '../features/trips/domain/trips.dart';
import '../features/trips/presentation/create_trip_screen.dart';
import '../features/trips/presentation/join_trip_screen.dart';
import '../features/trips/presentation/trip_detail_screen.dart';
import '../features/trips/presentation/trip_tools_screen.dart';
import '../features/trips/presentation/trips_screen.dart';
import '../l10n/gen/app_localizations.dart';
import 'routes.dart';

/// Pure redirect rule, kept separate so it can be unit-tested.
String? resolveRedirect(SessionState session, String path) {
  final isAuthPath = Routes.publicPaths.contains(path) && path != Routes.splash;
  return switch (session) {
    SessionChecking() ||
    SessionOffline() => path == Routes.splash ? null : Routes.splash,
    SessionUnauthenticated() => isAuthPath ? null : Routes.login,
    // New users must finish onboarding before reaching the app.
    SessionAuthenticated(:final user) when user.onboardingRequired =>
      path == Routes.onboarding ? null : Routes.onboarding,
    SessionAuthenticated() =>
      Routes.publicPaths.contains(path) || path == Routes.onboarding
          ? Routes.explore
          : null,
  };
}

/// `tripsense://trips/join?token=x` arrives with `trips` as the host; map it
/// onto the in-app path `/trips/join?token=x`.
String? normalizeDeepLink(Uri uri) {
  if (uri.scheme != 'tripsense' || uri.host.isEmpty) return null;
  return Uri(
    path: '/${uri.host}${uri.path}',
    query: uri.hasQuery ? uri.query : null,
  ).toString();
}

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            EmptyView(
              message: l10n.errNotFound,
              icon: AppIcons.magnifyingGlass,
            ),
            TextButton(
              onPressed: () => context.go(Routes.explore),
              child: Text(l10n.commonBackHome),
            ),
          ],
        ),
      ),
    );
  }
}

/// A tab-style screen (own header, no app bar) shown on its own, with a back
/// button where the tabs have the menu button.
class _Pushed extends StatelessWidget {
  const _Pushed(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    // No app bar here to set the status icons for the page's colour.
    value: Theme.of(context).brightness == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark,
    child: Scaffold(
      body: SafeArea(
        child: ShellScope(
          leading: Builder(
            builder: (context) => linkBack(context) ?? const BackButton(),
          ),
          child: child,
        ),
      ),
    ),
  );
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final sessionChanged = ValueNotifier<int>(0);
  String? pendingLocation;
  // After a sign-out the screen on display belongs to the previous user, so
  // it must not become the place the next sign-in resumes at.
  var signedOut = false;
  ref.listen(sessionControllerProvider, (previous, next) {
    if (previous is SessionAuthenticated && next is SessionUnauthenticated) {
      signedOut = true;
      pendingLocation = null;
    } else if (next is SessionAuthenticated) {
      signedOut = false;
    }
    sessionChanged.value++;
  });
  ref.listen(introProvider, (_, _) => sessionChanged.value++);
  final analyticsObserver = ref
      .read(analyticsServiceProvider)
      .navigatorObserver;

  final router = GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: sessionChanged,
    observers: [?analyticsObserver],
    // Never show the router exception for a bad or outdated link.
    errorBuilder: (_, _) => const NotFoundScreen(),
    redirect: (context, state) {
      final deepLink = normalizeDeepLink(state.uri);
      if (deepLink != null) return deepLink;
      // While the opening animation plays, route as if the session were still
      // being restored: the splash stays up and a link waits its turn.
      final session = ref.read(introProvider) == IntroPhase.playing
          ? const SessionChecking()
          : ref.read(sessionControllerProvider);
      final path = state.uri.path;
      final target = resolveRedirect(session, path);
      // Remember where a link pointed while the session is still restoring
      // or the user has to sign in first.
      if (target != null &&
          !signedOut &&
          session is! SessionAuthenticated &&
          !Routes.publicPaths.contains(path)) {
        pendingLocation = state.uri.toString();
      }
      if (session is SessionAuthenticated &&
          target == Routes.explore &&
          pendingLocation != null) {
        final resume = pendingLocation;
        pendingLocation = null;
        return resume;
      }
      return target;
    },
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: Routes.loginPassword,
        // The second step means nothing without the email from the first.
        redirect: (_, state) =>
            (state.uri.queryParameters[Routes.emailParam] ?? '').isEmpty
            ? Routes.login
            : null,
        builder: (_, state) => LoginPasswordScreen(
          email: state.uri.queryParameters[Routes.emailParam] ?? '',
        ),
      ),
      GoRoute(
        path: Routes.register,
        builder: (_, state) => RegisterScreen(
          initialEmail: state.uri.queryParameters[Routes.emailParam] ?? '',
        ),
      ),
      GoRoute(
        path: Routes.registerPassword,
        redirect: (_, state) =>
            (state.uri.queryParameters[Routes.emailParam] ?? '').isEmpty
            ? Routes.register
            : null,
        builder: (_, state) => RegisterPasswordScreen(
          email: state.uri.queryParameters[Routes.emailParam] ?? '',
        ),
      ),
      GoRoute(
        path: Routes.verifyEmail,
        builder: (_, state) => VerifyEmailScreen(
          email: state.uri.queryParameters[Routes.emailParam] ?? '',
        ),
      ),
      GoRoute(
        path: Routes.forgotPassword,
        builder: (_, state) => ForgotPasswordScreen(
          initialEmail: state.uri.queryParameters[Routes.emailParam] ?? '',
        ),
      ),
      GoRoute(
        path: Routes.resetPassword,
        builder: (_, state) => ResetPasswordScreen(
          email: state.uri.queryParameters[Routes.emailParam] ?? '',
        ),
      ),
      GoRoute(
        path: Routes.resetNewPassword,
        // The code travels as `extra` to stay out of the URL; without it
        // (a link, a restored app) the flow starts again at the code.
        redirect: (_, state) => state.extra is String
            ? null
            : Routes.withEmail(
                Routes.resetPassword,
                state.uri.queryParameters[Routes.emailParam] ?? '',
              ),
        builder: (_, state) => ResetNewPasswordScreen(
          email: state.uri.queryParameters[Routes.emailParam] ?? '',
          code: state.extra! as String,
        ),
      ),
      GoRoute(
        path: Routes.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
      // Bottom tabs.
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => MainShell(navigationShell: shell),
        branches: [
          for (final (path, screen) in const <(String, Widget)>[
            (Routes.explore, ExploreScreen()),
            (Routes.chat, ConversationsScreen()),
            (Routes.trips, TripsScreen()),
            (Routes.aiPlanner, PlannerScreen()),
            (Routes.saved, SavedScreen()),
          ])
            StatefulShellBranch(
              routes: [GoRoute(path: path, builder: (_, _) => screen)],
            ),
        ],
      ),
      // Reached from the side panel.
      GoRoute(path: Routes.profile, builder: (_, _) => const ProfileScreen()),
      // Opened from the side panel.
      GoRoute(
        path: Routes.community,
        builder: (_, _) => const CommunityScreen(),
      ),
      GoRoute(
        path: Routes.communityCompose,
        builder: (_, state) => ComposePostScreen(
          trip: state.extra is Trip ? state.extra as Trip : null,
        ),
      ),
      GoRoute(
        path: Routes.communitySaved,
        builder: (_, _) => const SavedPostsScreen(),
      ),
      GoRoute(
        path: Routes.communityPostPattern,
        builder: (_, state) => PostDetailScreen(
          postId: state.pathParameters['id'] ?? '',
          initial: state.extra is SocialPost ? state.extra as SocialPost : null,
        ),
      ),
      GoRoute(
        path: Routes.communityUserPattern,
        builder: (_, state) => CommunityUserScreen(
          userId: state.pathParameters['id'] ?? '',
          author: state.extra is PostAuthor ? state.extra as PostAuthor : null,
        ),
      ),
      GoRoute(
        path: Routes.reservations,
        builder: (_, _) => const ReservationsHubScreen(),
      ),
      GoRoute(path: Routes.hotels, builder: (_, _) => const HotelsScreen()),
      GoRoute(
        path: Routes.hotelBookingPattern,
        builder: (_, state) =>
            HotelBookingScreen(bookingId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: Routes.restaurants,
        builder: (_, _) => const RestaurantsScreen(),
      ),
      GoRoute(
        path: Routes.restaurantPattern,
        builder: (_, state) => RestaurantDetailScreen(
          restaurantId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(path: Routes.guides, builder: (_, _) => const GuidesScreen()),
      GoRoute(
        path: Routes.guidePattern,
        builder: (_, state) =>
            GuideDetailScreen(guideId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: Routes.guideInquiries,
        builder: (_, _) => const GuideInquiriesScreen(),
      ),
      GoRoute(
        path: Routes.guideInquiryPattern,
        builder: (_, state) => GuideInquiryDetailScreen(
          inquiryId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(path: Routes.rentals, builder: (_, _) => const RentalsScreen()),
      GoRoute(
        path: Routes.tripLivePattern,
        builder: (_, state) => LiveLocationScreen(
          tripId: state.pathParameters['id'] ?? '',
          tripName: state.extra is Trip ? (state.extra as Trip).name : null,
        ),
      ),
      GoRoute(
        path: Routes.tripExpensesPattern,
        builder: (_, state) =>
            TripExpensesScreen(tripId: state.pathParameters['id'] ?? ''),
      ),
      // The budget is part of the trip page now; old links land there.
      GoRoute(
        path: Routes.tripBudgetPattern,
        redirect: (_, state) => Routes.trip(state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: Routes.tripToolsPattern,
        builder: (_, state) =>
            TripToolsScreen(tripId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: Routes.supportCases,
        builder: (_, _) => const SupportCasesScreen(),
      ),
      GoRoute(
        path: Routes.profileEdit,
        builder: (_, _) => const EditProfileScreen(),
      ),
      GoRoute(path: Routes.settings, builder: (_, _) => const SettingsScreen()),
      GoRoute(path: Routes.support, builder: (_, _) => const SupportScreen()),
      // Collections are managed in the Saved tab; links land there.
      GoRoute(path: Routes.collections, redirect: (_, _) => Routes.saved),
      GoRoute(
        path: Routes.collectionDetailPattern,
        builder: (_, state) => _Pushed(
          SavedScreen(initialCollectionId: state.pathParameters['id']),
        ),
      ),
      GoRoute(path: Routes.calendar, builder: (_, _) => const CalendarScreen()),
      GoRoute(path: Routes.chatNew, builder: (_, _) => const NewChatScreen()),
      GoRoute(
        path: Routes.notifications,
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: Routes.chatBlocked,
        builder: (_, _) => const BlockedUsersScreen(),
      ),
      GoRoute(
        path: Routes.chatThreadPattern,
        builder: (_, state) =>
            ChatThreadScreen(conversationId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: Routes.tripNew,
        builder: (_, _) => const CreateTripScreen(),
      ),
      GoRoute(
        path: Routes.tripJoin,
        builder: (_, state) => JoinTripScreen(
          token: state.uri.queryParameters[Routes.tokenParam] ?? '',
        ),
      ),
      GoRoute(
        path: Routes.tripPattern,
        builder: (_, state) {
          final extra = state.extra;
          return TripDetailScreen(
            tripId: state.pathParameters['id'] ?? '',
            initial: extra is Trip ? extra : null,
          );
        },
      ),
      GoRoute(
        path: Routes.placePattern,
        builder: (_, state) {
          final extra = state.extra;
          return PlaceDetailScreen(
            place: extra is Place
                ? extra
                : Place(id: state.pathParameters['id'] ?? '', name: ''),
          );
        },
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    sessionChanged.dispose();
  });
  return router;
});
