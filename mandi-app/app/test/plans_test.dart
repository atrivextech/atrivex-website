import 'package:flutter_test/flutter_test.dart';
import 'package:mandi_app/core/config/plans.dart';

void main() {
  final now = DateTime.utc(2026, 11, 28, 6);

  test('prices include GST and match the server', () {
    expect(plans[PlanId.basic]!.monthlyPaise, 49900);
    expect(plans[PlanId.basic]!.yearlyPaise, 499900);
    expect(plans[PlanId.premium]!.monthlyPaise, 99900);
    expect(plans[PlanId.premium]!.yearlyPaise, 999900);
  });

  test('limits per plan', () {
    expect(plans[PlanId.free]!.limits.activeFarmers, 2);
    expect(plans[PlanId.basic]!.limits.activeFarmers, 25);
    expect(plans[PlanId.basic]!.limits.staff, 1);
    expect(plans[PlanId.premium]!.limits.activeFarmers, 200);
    expect(plans[PlanId.premium]!.limits.staff, 5);
    expect(plans[PlanId.premium]!.limits.crops, isNull);
  });

  test('cheapest plan for a feature', () {
    expect(minimumPlanFor(Feature.courtCases), PlanId.basic);
    expect(minimumPlanFor(Feature.stockAndBuyers), PlanId.premium);
  });

  test('trial, grace and read-only (same rules as the server)', () {
    final trial = SubscriptionState(plan: PlanId.free, trialEndsAt: now.add(const Duration(days: 3)));
    expect(trial.effective(now).plan, PlanId.premium);
    expect(trial.trialDaysLeft(now), 3);
    expect(trial.trialDaysLeft(now.add(const Duration(hours: 1))), 3); // 2 days 23 h → 3
    expect(trial.trialDaysLeft(now.add(const Duration(days: 3))), isNull);

    final grace = SubscriptionState(plan: PlanId.basic, validUntil: now.subtract(const Duration(days: 3)));
    expect(grace.effective(now).mode, AccessMode.grace);

    final expired = SubscriptionState(plan: PlanId.basic, validUntil: now.subtract(const Duration(days: 8)));
    expect(expired.effective(now), (plan: PlanId.free, mode: AccessMode.readOnly));
    expect(expired.has(Feature.courtCases, now), isFalse);
  });

  test('reads the Firestore map', () {
    final s = SubscriptionState.fromMap({'plan': 'premium', 'validUntil': now.millisecondsSinceEpoch});
    expect(s.plan, PlanId.premium);
    expect(s.validUntil, now.toLocal());
  });
}
