import 'package:material_ui/material_ui.dart';

import '../../core/config/plans.dart';
import '../../core/scope/app_scope.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/widgets/plan_banner.dart';
import '../cheques/cheques_screen.dart';
import '../court_cases/court_cases_screen.dart';
import '../day_book/day_book_screen.dart';
import '../day_close/day_close_screen.dart';
import '../deliveries/deliveries_screen.dart';
import '../expenses/expenses_screen.dart';
import '../reports/reports_screen.dart';
import '../trading/trading_screens.dart';
import 'modules.dart';

/// Opens a module, or a "locked" card when the current plan doesn't include it.
class ModuleScreen extends StatelessWidget {
  const ModuleScreen({super.key, required this.module});

  final AppModule module;

  Widget _body() => switch (module) {
        AppModule.ledger => const DayBookScreen(),
        AppModule.deliveries || AppModule.settlements => const DeliveriesScreen(),
        AppModule.cheques => const ChequesScreen(),
        AppModule.courtCases => const CourtCasesScreen(),
        AppModule.expenses => const ExpensesScreen(),
        AppModule.cashRegister || AppModule.dayClose => const DayCloseScreen(),
        AppModule.stock => const StockScreen(),
        AppModule.buyers => const BuyersScreen(),
        AppModule.reports => const ReportsScreen(),
      };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(module.title(l))),
      body: ValueListenableBuilder<SubscriptionState>(
        valueListenable: AppScope.of(context).subscription,
        builder: (context, sub, _) {
          final feature = module.feature;
          if (feature != null && !sub.has(feature, DateTime.now())) return LockedFeature(feature: feature);
          return _body();
        },
      ),
    );
  }
}
