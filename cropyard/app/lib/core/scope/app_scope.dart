import 'package:flutter/widgets.dart';

import '../config/plans.dart';
import '../locale/locale_controller.dart';

/// App-wide services, available to every screen via `AppScope.of(context)`.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.locale,
    required this.firebaseReady,
    required this.subscription,
    required this.mandiId,
    required super.child,
  });

  final LocaleController locale;

  /// False until `flutterfire configure` has been run (see README).
  final bool firebaseReady;

  /// The current mandi's subscription (from mandis/{id}.subscription once signed in).
  final ValueNotifier<SubscriptionState> subscription;

  /// The mandi the signed-in user is working in (null before sign-in / mandi setup).
  final ValueNotifier<String?> mandiId;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope missing above this widget');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      locale != oldWidget.locale ||
      firebaseReady != oldWidget.firebaseReady ||
      subscription != oldWidget.subscription ||
      mandiId != oldWidget.mandiId;
}
