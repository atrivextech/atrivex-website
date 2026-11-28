import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/locale/locale_controller.dart';
import 'core/routing/app_router.dart';
import 'core/scope/app_scope.dart';
import 'core/security/app_lock.dart';
import 'core/session/session.dart';
import 'core/theme/app_theme.dart';
import 'l10n/generated/app_localizations.dart';

class CropYardApp extends StatefulWidget {
  const CropYardApp({super.key, required this.locale, required this.firebaseReady});

  final LocaleController locale;
  final bool firebaseReady;

  @override
  State<CropYardApp> createState() => _CropYardAppState();
}

class _CropYardAppState extends State<CropYardApp> {
  late final Session _session = Session(firebaseReady: widget.firebaseReady)..start();
  late final GoRouter _router = buildRouter(widget.locale, _session);

  @override
  void dispose() {
    _router.dispose();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      locale: widget.locale,
      session: _session,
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
          builder: (context, child) => AppLock(child: child ?? const SizedBox.shrink()),
        ),
      ),
    );
  }
}
