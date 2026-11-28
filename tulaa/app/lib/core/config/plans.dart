/// Mirror of functions/src/config/plans.ts — used by the app for DISPLAY and gating only.
/// The server is the source of truth and enforces every limit. Keep both files in sync.
/// All prices are in paise and include 18% GST.
library;

enum PlanId { free, basic, premium }

enum Feature {
  farmerOtpConfirmation,
  excelImport,
  dayClose,
  cashRegister,
  expenses,
  chequesAndNotes,
  courtCases,
  guarantor,
  staffRoles,
  auditLog,
  stockAndBuyers,
  cropValueVsOutstanding,
  rateBroadcast,
  bestMarketToday,
  seasonClose,
}

/// `null` means unlimited.
class PlanLimits {
  const PlanLimits({
    required this.staff,
    required this.activeFarmers,
    required this.crops,
    required this.courtCases,
    required this.idDocsPerFarmer,
    required this.marketSearchesPerDay,
    required this.priceAlerts,
    required this.compareMarkets,
    required this.priceHistoryDays,
  });

  final int staff;
  final int activeFarmers;
  final int? crops;
  final int? courtCases;
  final int? idDocsPerFarmer;
  final int? marketSearchesPerDay;
  final int? priceAlerts;
  final int compareMarkets;
  final int priceHistoryDays;
}

class Plan {
  const Plan({
    required this.id,
    required this.monthlyPaise,
    required this.yearlyPaise,
    required this.limits,
    required this.features,
  });

  final PlanId id;
  final int monthlyPaise;
  final int yearlyPaise;
  final PlanLimits limits;
  final Set<Feature> features;

  bool has(Feature f) => features.contains(f);
}

const _basicFeatures = <Feature>{
  Feature.farmerOtpConfirmation,
  Feature.excelImport,
  Feature.dayClose,
  Feature.cashRegister,
  Feature.expenses,
  Feature.chequesAndNotes,
  Feature.courtCases,
  Feature.guarantor,
};

const plans = <PlanId, Plan>{
  PlanId.free: Plan(
    id: PlanId.free,
    monthlyPaise: 0,
    yearlyPaise: 0,
    limits: PlanLimits(
      staff: 0,
      activeFarmers: 2,
      crops: 1,
      courtCases: 0,
      idDocsPerFarmer: 0,
      marketSearchesPerDay: 3,
      priceAlerts: 0,
      compareMarkets: 0,
      priceHistoryDays: 0,
    ),
    features: <Feature>{},
  ),
  PlanId.basic: Plan(
    id: PlanId.basic,
    monthlyPaise: 49900,
    yearlyPaise: 499900,
    limits: PlanLimits(
      staff: 1,
      activeFarmers: 25,
      crops: 1,
      courtCases: 5,
      idDocsPerFarmer: 2,
      marketSearchesPerDay: null,
      priceAlerts: 1,
      compareMarkets: 2,
      priceHistoryDays: 30,
    ),
    features: _basicFeatures,
  ),
  PlanId.premium: Plan(
    id: PlanId.premium,
    monthlyPaise: 99900,
    yearlyPaise: 999900,
    limits: PlanLimits(
      staff: 5,
      activeFarmers: 200,
      crops: null,
      courtCases: null,
      idDocsPerFarmer: null,
      marketSearchesPerDay: null,
      priceAlerts: null,
      compareMarkets: 5,
      priceHistoryDays: 365,
    ),
    features: <Feature>{...Feature.values},
  ),
};

/// Cheapest plan that includes [feature].
PlanId minimumPlanFor(Feature feature) =>
    PlanId.values.firstWhere((p) => plans[p]!.has(feature), orElse: () => PlanId.premium);

const graceDays = 7;

enum AccessMode { full, grace, readOnly }

class SubscriptionState {
  const SubscriptionState({required this.plan, this.validUntil, this.trialEndsAt});

  const SubscriptionState.free() : this(plan: PlanId.free);

  final PlanId plan;
  final DateTime? validUntil;
  final DateTime? trialEndsAt;

  factory SubscriptionState.fromMap(Map<String, dynamic>? m) {
    if (m == null) return const SubscriptionState.free();
    DateTime? ms(Object? v) => v is int ? DateTime.fromMillisecondsSinceEpoch(v) : null;
    return SubscriptionState(
      plan: PlanId.values.firstWhere((p) => p.name == m['plan'], orElse: () => PlanId.free),
      validUntil: ms(m['validUntil']),
      trialEndsAt: ms(m['trialEndsAt']),
    );
  }

  /// Same rules as `effectivePlan` on the server.
  ({PlanId plan, AccessMode mode}) effective(DateTime now) {
    if (trialEndsAt != null && now.isBefore(trialEndsAt!)) {
      return (plan: PlanId.premium, mode: AccessMode.full);
    }
    if (plan == PlanId.free) return (plan: PlanId.free, mode: AccessMode.full);
    final until = validUntil ?? DateTime.fromMillisecondsSinceEpoch(0);
    if (!now.isAfter(until)) return (plan: plan, mode: AccessMode.full);
    if (!now.isAfter(until.add(const Duration(days: graceDays)))) {
      return (plan: plan, mode: AccessMode.grace);
    }
    return (plan: PlanId.free, mode: AccessMode.readOnly);
  }

  bool has(Feature f, DateTime now) => plans[effective(now).plan]!.has(f);

  int? trialDaysLeft(DateTime now) {
    if (trialEndsAt == null || !now.isBefore(trialEndsAt!)) return null;
    return (trialEndsAt!.difference(now).inMinutes / (24 * 60)).ceil(); // partial day counts as a day
  }
}
