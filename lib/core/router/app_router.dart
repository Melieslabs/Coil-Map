import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/domain/app_user.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/signup_screen.dart';
import '../../features/bookings/presentation/booking_screen.dart';
import '../../features/bookings/presentation/my_bookings_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/salons/presentation/home_screen.dart';
import '../../features/salons/presentation/salon_detail_screen.dart';
import '../../features/salons/presentation/search_results_screen.dart';
import '../../features/stylist/presentation/create_edit_listing_screen.dart';
import '../../features/stylist/presentation/payment_screen.dart';
import '../../features/stylist/presentation/stylist_dashboard_screen.dart';

// NOTE: rebuilding a Provider<GoRouter> on every auth change recreates the
// router and can drop navigation state. Fine for v1 (auth changes are rare:
// login/logout/signup). If this becomes noticeable, switch to GoRouter's
// `refreshListenable` fed by a ChangeNotifier wrapping authStateProvider,
// instead of rebuilding the whole router object.
final routerProvider = Provider<GoRouter>((ref) {
  final appUserAsync = ref.watch(currentAppUserProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final loggingIn = state.matchedLocation == '/login' ||
          state.matchedLocation == '/signup';
      final signedIn = appUserAsync.valueOrNull != null;

      if (!signedIn && !loggingIn) return '/login';
      if (signedIn && loggingIn) {
        final role = appUserAsync.value!.role;
        return role == UserRole.stylist ? '/stylist' : '/home';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (_, __) => const SignupScreen()),
      GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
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
      GoRoute(path: '/bookings', builder: (_, __) => const MyBookingsScreen()),
      GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      GoRoute(
          path: '/stylist',
          builder: (_, __) => const StylistDashboardScreen()),
      GoRoute(
          path: '/stylist/listing',
          builder: (_, __) => const CreateEditListingScreen()),
      GoRoute(
          path: '/stylist/payment', builder: (_, __) => const PaymentScreen()),
    ],
  );
});
