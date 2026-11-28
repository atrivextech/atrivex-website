import { PLANS, type PlanId, type SubscriptionState } from '../config/plans';

export class SubscriptionError extends Error {
  constructor(
    public readonly reason: 'premium-active' | 'invalid',
    message: string,
  ) {
    super(message);
  }
}

/** Add calendar months in UTC (31 Jan + 1 month → 28/29 Feb, never 3 Mar). */
export function addMonths(ms: number, months: number): number {
  const d = new Date(ms);
  const day = d.getUTCDate();
  d.setUTCDate(1);
  d.setUTCMonth(d.getUTCMonth() + months);
  const lastDay = new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth() + 1, 0)).getUTCDate();
  d.setUTCDate(Math.min(day, lastDay));
  return d.getTime();
}

/**
 * New subscription after redeeming a code for `plan` × `months`.
 *
 * - Same plan still active → extends from the current expiry (early renewal loses nothing).
 * - Free trial running → the paid period starts when the trial ends.
 * - Basic active, Premium code → unused Basic time is converted by value
 *   (₹4,999 : ₹9,999) into Premium time and added on top.
 * - Premium active, Basic code → refused (almost always a wrong code); use it after expiry.
 * - Otherwise → starts now.
 */
export function applyCode(
  current: SubscriptionState,
  plan: Exclude<PlanId, 'free'>,
  months: number,
  now: number,
): SubscriptionState {
  if (!Number.isInteger(months) || months <= 0) throw new SubscriptionError('invalid', 'months must be positive');

  const paidActive = current.plan !== 'free' && (current.validUntil ?? 0) > now;
  let start = now;
  let bonusMs = 0;

  if (paidActive && current.plan === plan) {
    start = current.validUntil as number;
  } else if (paidActive && current.plan === 'basic' && plan === 'premium') {
    const remaining = (current.validUntil as number) - now;
    bonusMs = Math.floor((remaining * PLANS.basic.yearlyPaise) / PLANS.premium.yearlyPaise);
  } else if (paidActive && current.plan === 'premium' && plan === 'basic') {
    throw new SubscriptionError(
      'premium-active',
      'Premium is active. A Basic code can be used after Premium expires.',
    );
  } else if (current.trialEndsAt && current.trialEndsAt > now) {
    start = current.trialEndsAt;
  }

  return {
    ...current,
    plan,
    validUntil: addMonths(start, months) + bonusMs,
  };
}
