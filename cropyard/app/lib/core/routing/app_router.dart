import 'package:go_router/go_router.dart';

import '../../features/home/home_shell.dart';
import '../../features/more/modules.dart';
import '../../features/onboarding/language_screen.dart';
import '../../features/placeholder/module_placeholder_screen.dart';
import '../../features/subscription/activate_code_screen.dart';
import '../locale/locale_controller.dart';

/// First launch → language screen. After that → home with bottom navigation.
GoRouter buildRouter(LocaleController locale) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: locale,
    redirect: (context, state) {
      final atLanguage = state.matchedLocation == '/language';
      if (locale.value == null && !atLanguage) return '/language';
      return null;
    },
    routes: [
      GoRoute(path: '/language', builder: (context, state) => const LanguageScreen()),
      GoRoute(path: '/', builder: (context, state) => const HomeShell()),
      GoRoute(path: '/activate', builder: (context, state) => const ActivateCodeScreen()),
      GoRoute(
        path: '/module/:id',
        builder: (context, state) => ModulePlaceholderScreen(module: AppModule.fromId(state.pathParameters['id'])),
      ),
    ],
  );
}
