import 'package:material_ui/material_ui.dart';

import '../../core/config/plans.dart';
import '../../l10n/generated/app_localizations.dart';

/// Every module in the app, the plan feature that unlocks it (null = all plans) and its title.
enum AppModule {
  ledger(Icons.menu_book_outlined, null),
  deliveries(Icons.scale_outlined, null),
  settlements(Icons.receipt_long_outlined, null),
  cheques(Icons.payments_outlined, Feature.chequesAndNotes),
  courtCases(Icons.gavel_outlined, Feature.courtCases),
  expenses(Icons.account_balance_wallet_outlined, Feature.expenses),
  cashRegister(Icons.point_of_sale_outlined, Feature.cashRegister),
  dayClose(Icons.lock_clock_outlined, Feature.dayClose),
  stock(Icons.warehouse_outlined, Feature.stockAndBuyers),
  buyers(Icons.storefront_outlined, Feature.stockAndBuyers),
  reports(Icons.bar_chart_outlined, null);

  const AppModule(this.icon, this.feature);

  final IconData icon;
  final Feature? feature;

  static AppModule fromId(String? id) =>
      AppModule.values.firstWhere((m) => m.name == id, orElse: () => AppModule.ledger);

  String title(AppLocalizations l) => switch (this) {
        AppModule.ledger => l.ledger,
        AppModule.deliveries => l.deliveries,
        AppModule.settlements => l.settlements,
        AppModule.cheques => l.cheques,
        AppModule.courtCases => l.courtCases,
        AppModule.expenses => l.expenses,
        AppModule.cashRegister => l.cashRegister,
        AppModule.dayClose => l.dayClose,
        AppModule.stock => l.stock,
        AppModule.buyers => l.buyers,
        AppModule.reports => l.reports,
      };
}

String planName(AppLocalizations l, PlanId id) => switch (id) {
      PlanId.free => l.planFree,
      PlanId.basic => l.planBasic,
      PlanId.premium => l.planPremium,
    };
