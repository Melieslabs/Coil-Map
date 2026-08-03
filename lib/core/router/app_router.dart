import 'package:coilmap/features/salons/presentation/splash_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/domain/app_user.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/signup_screen.dart';
import '../../features/bookings/presentation/booking_screen.dart';
import '../../features/bookings/presentation/my_bookings_screen.dart';
import '../../features/profile/presentation/edit_profile_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/salons/presentation/home_screen.dart';
import '../../features/salons/presentation/salon_detail_screen.dart';
import '../../features/salons/presentation/search_results_screen.dart';
import '../../features/stylist/presentation/create_edit_listing_screen.dart';
import '../../features/stylist/presentation/payment_screen.dart';
import '../../features/stylist/presentation/stylist_dashboard_screen.dart';
import '../../widgets/floating_nav.dart';

final _homeNavKey = GlobalKey<NavigatorState>(debugLabel: 'homeBranch');
final _bookingsNavKey = GlobalKey<NavigatorState>(debugLabel: 'bookingsBranch');
final _profileNavKey = GlobalKey<NavigatorState>(debugLabel: 'profileBranch');

final routerProvider = Provider<GoRouter>((ref) {
  final appUserAsync = ref.watch(currentAppUserProvider);

  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      final loggingIn = state.matchedLocation == '/login' ||
          state.matchedLocation == '/signup';
      final onSplash = state.matchedLocation == '/splash';

      if (appUserAsync.isLoading) {
        return onSplash ? null : '/splash';
      }

      final signedIn = appUserAsync.valueOrNull != null;

      if (!signedIn) {
        return loggingIn ? null : '/login';
      }

      // Signed in — never leave a signed-in user sitting on splash or
      // the login/signup screens.
      final role = appUserAsync.value!.role;
      final target = role == UserRole.stylist ? '/stylist' : '/home';
      return (loggingIn || onSplash) ? target : null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (_, __) => const SignupScreen()),

      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            ConsumerShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            navigatorKey: _homeNavKey,
            routes: [
              GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _bookingsNavKey,
            routes: [
              GoRoute(
                  path: '/bookings',
                  builder: (_, __) => const MyBookingsScreen()),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _profileNavKey,
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, __) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (_, __) => const EditProfileScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),

      GoRoute(
        path: '/search',
        builder: (context, state) =>
            SearchResultsScreen(initialCategory: state.extra as String?),
      ),
      GoRoute(
        path: '/salon/:id',
        builder: (context, state) =>
            SalonDetailScreen(salonId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'book',
            builder: (context, state) =>
                BookingScreen(salonId: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
          path: '/stylist',
          builder: (_, __) => const StylistDashboardScreen()),
      GoRoute(
          path: '/stylist/listing',
          builder: (_, __) => const CreateEditListingScreen()),
      GoRoute(
          path: '/stylist/payment', builder: (_, __) => const PaymentScreen()),
      GoRoute(
        path: '/stylist/profile',
        builder: (_, __) => const ProfileScreen(),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (_, __) => const EditProfileScreen(),
          ),
        ],
      ),
    ],
  );
});