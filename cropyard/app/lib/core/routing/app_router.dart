import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/phone_login_screen.dart';
import '../../features/deliveries/bill_screen.dart';
import '../../features/deliveries/delivery_form_screen.dart';
import '../../features/farmer_app/farmer_home_screen.dart';
import '../../features/farmers/farmer_detail_screen.dart';
import '../../features/home/home_shell.dart';
import '../../features/more/module_screen.dart';
import '../../features/more/modules.dart';
import '../../features/onboarding/language_screen.dart';
import '../../features/onboarding/mandi_setup_screen.dart';
import '../../features/onboarding/role_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/subscription/activate_code_screen.dart';
import '../locale/locale_controller.dart';
import '../session/session.dart';

/// language → sign-in → (mandi owner/staff app | farmer app | onboarding).
/// Without Firebase configured the app opens straight to the owner shell in offline/demo mode.
GoRouter buildRouter(LocaleController locale, Session session) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: Listenable.merge([locale, session]),
    redirect: (context, state) => redirectFor(state.matchedLocation, locale: locale.value, session: session),
    routes: [
      GoRoute(path: '/language', builder: (context, state) => const LanguageScreen()),
      GoRoute(path: '/login', builder: (context, state) => const PhoneLoginScreen()),
      GoRoute(path: '/loading', builder: (context, state) => const Scaffold(body: Center(child: CircularProgressIndicator()))),
      GoRoute(path: '/onboarding', builder: (context, state) => const RoleScreen()),
      GoRoute(path: '/setup-mandi', builder: (context, state) => const MandiSetupScreen()),
      GoRoute(path: '/farmer', builder: (context, state) => const FarmerHomeScreen()),
      GoRoute(path: '/', builder: (context, state) => const HomeShell()),
      GoRoute(path: '/activate', builder: (context, state) => const ActivateCodeScreen()),
      GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
      GoRoute(path: '/settings/staff', builder: (context, state) => const StaffScreen()),
      GoRoute(path: '/farmers/:id', builder: (context, state) => FarmerDetailScreen(farmerId: state.pathParameters['id']!)),
      GoRoute(path: '/delivery/new', builder: (context, state) => DeliveryFormScreen(farmerId: state.uri.queryParameters['farmerId'])),
      GoRoute(path: '/delivery/:id', builder: (context, state) => BillScreen(deliveryId: state.pathParameters['id']!)),
      GoRoute(path: '/module/:id', builder: (context, state) => ModuleScreen(module: AppModule.fromId(state.pathParameters['id']))),
    ],
  );
}

/// Pure so it can be unit-tested.
@visibleForTesting
String? redirectFor(String location, {required Locale? locale, required Session session}) {
  if (locale == null) return location == '/language' ? null : '/language';
  if (location == '/language') return null;
  if (!session.firebaseReady) return location == '/login' ? '/' : null;
  if (session.user == null) return location == '/login' ? null : '/login';
  if (session.loading) return location == '/loading' ? null : '/loading';
  const common = {'/settings', '/activate', '/setup-mandi'};
  if (common.contains(location)) return null;
  if (session.isStaffApp) {
    return const {'/login', '/loading', '/onboarding', '/farmer'}.contains(location) ? '/' : null;
  }
  if (session.isFarmerApp) return location == '/farmer' ? null : '/farmer';
  return location == '/onboarding' ? null : '/onboarding';
}
