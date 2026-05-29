import 'package:go_router/go_router.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/identity_verification_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/home/presentation/screens/home_shell.dart';
import '../../features/ride/presentation/screens/scan_bike_screen.dart';
import '../../features/ride/presentation/screens/ride_active_screen.dart';
import '../../features/ride/presentation/screens/ride_summary_screen.dart';
import '../../features/ride/presentation/screens/ride_history_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', name: 'splash', builder: (context, state) => const SplashScreen()),
    GoRoute(path: '/login', name: 'login', builder: (context, state) => const LoginScreen()),
    GoRoute(path: '/register', name: 'register', builder: (context, state) => const RegisterScreen()),
    GoRoute(path: '/identity-verification', name: 'identity-verification', builder: (context, state) => const IdentityVerificationScreen()),
    GoRoute(path: '/onboarding', name: 'onboarding', builder: (context, state) => const OnboardingScreen()),
    GoRoute(path: '/home', name: 'home', builder: (context, state) => const HomeShell()),
    GoRoute(path: '/scan', name: 'scan', builder: (context, state) => const ScanBikeScreen()),
    GoRoute(path: '/ride-active', name: 'ride-active', builder: (context, state) => const RideActiveScreen()),
    GoRoute(path: '/ride-summary', name: 'ride-summary', builder: (context, state) => const RideSummaryScreen()),
    GoRoute(path: '/ride-history', name: 'ride-history', builder: (context, state) => const RideHistoryScreen()),
  ],
);
