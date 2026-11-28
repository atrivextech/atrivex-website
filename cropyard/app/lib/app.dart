import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'core/config/plans.dart';
import 'core/locale/locale_controller.dart';
import 'core/routing/app_router.dart';
import 'core/scope/app_scope.dart';
import 'core/theme/app_theme.dart';
import 'l10n/generated/app_localizations.dart';

class MandiApp extends StatefulWidget {
  const MandiApp({super.key, required this.locale, required this.firebaseReady});

  final LocaleController locale;
  final bool firebaseReady;

  @override
  State<MandiApp> createState() => _MandiAppState();
}

class _MandiAppState extends State<MandiApp> {
  late final GoRouter _router = buildRouter(widget.locale);

  // Until sign-in and mandi setup are built, new installs behave like a fresh mandi on the trial.
  final _subscription = ValueNotifier<SubscriptionState>(
    SubscriptionState(plan: PlanId.free, trialEndsAt: DateTime.now().add(const Duration(days: 30))),
  );
  final _mandiId = ValueNotifier<String?>(null);

  @override
  void dispose() {
    _router.dispose();
    _subscription.dispose();
    _mandiId.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      locale: widget.locale,
      firebaseReady: widget.firebaseReady,
      subscription: _subscription,
      mandiId: _mandiId,
      child: ValueListenableBuilder<Locale?>(
        valueListenable: widget.locale,
        builder: (context, locale, _) => MaterialApp.router(
          onGenerateTitle: (context) => AppLocalizations.of(context).appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          // material_ui's own Material/Cupertino/Widgets translations (kn, hi, ta, te included).
          // Not AppLocalizations.localizationsDelegates: that list uses flutter_localizations'
          // delegates, which the decoupled material_ui widgets no longer read.
          localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
          routerConfig: _router,
        ),
      ),
    );
  }
}
