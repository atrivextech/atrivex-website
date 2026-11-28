import 'package:flutter/widgets.dart';

import '../config/plans.dart';
import '../locale/locale_controller.dart';
import '../session/session.dart';

/// App-wide services, available to every screen via `AppScope.of(context)`.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.locale, required this.session, required super.child});

  final LocaleController locale;
  final Session session;

  /// False until `flutterfire configure` has been run (see README).
  bool get firebaseReady => session.firebaseReady;

  /// The current mandi's subscription (mandis/{id}.subscription).
  ValueNotifier<SubscriptionState> get subscription => session.subscription;

  /// The mandi the signed-in user is working in.
  ValueNotifier<String?> get mandiId => session.mandiIdNotifier;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope missing above this widget');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => locale != oldWidget.locale || session != oldWidget.session;
}
