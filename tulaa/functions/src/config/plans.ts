/**
 * Single source of truth for plans, limits and prices.
 * All prices are in paise and INCLUDE 18% GST. Mirror any change in
 * app/lib/core/config/plans.dart (the app only uses it for display; the server enforces).
 */

export type PlanId = 'free' | 'basic' | 'premium';

export interface PlanLimits {
  staff: number;
  /** Active (non-archived) farmers. */
  activeFarmers: number;
  /** Crops (commodities, each with all its grades). `Infinity` = unlimited. */
  crops: number;
  /** Open court cases. */
  courtCases: number;
  /** ID-card documents stored per farmer. */
  idDocsPerFarmer: number;
  /** Market searches outside the user's own area, per day. */
  marketSearchesPerDay: number;
  priceAlerts: number;
  compareMarkets: number;
  priceHistoryDays: number;
}

export interface PlanFeatures {
  farmerOtpConfirmation: boolean;
  excelImport: boolean;
  dayClose: boolean;
  cashRegister: boolean;
  expenses: boolean;
  chequesAndNotes: boolean;
  courtCases: boolean;
  guarantor: boolean;
  staffRoles: boolean;
  auditLog: boolean;
  stockAndBuyers: boolean;
  cropValueVsOutstanding: boolean;
  rateBroadcast: boolean;
  bestMarketToday: boolean;
  seasonClose: boolean;
}

export interface Plan {
  id: PlanId;
  /** Monthly price incl. GST, paise. 0 for free. */
  monthlyPaise: number;
  /** Yearly (activation code) price incl. GST, paise. 0 if not sold yearly. */
  yearlyPaise: number;
  limits: PlanLimits;
  features: PlanFeatures;
}

const UNLIMITED = Number.POSITIVE_INFINITY;
export const DAY_MS = 24 * 60 * 60 * 1000;

export const PLANS: Record<PlanId, Plan> = {
  free: {
    id: 'free',
    monthlyPaise: 0,
    yearlyPaise: 0,
    limits: {
      staff: 0,
      activeFarmers: 2,
      crops: 1,
      courtCases: 0,
      idDocsPerFarmer: 0,
      marketSearchesPerDay: 3,
      priceAlerts: 0,
      compareMarkets: 0,
      priceHistoryDays: 0,
    },
    features: {
      farmerOtpConfirmation: false,
      excelImport: false,
      dayClose: false,
      cashRegister: false,
      expenses: false,
      chequesAndNotes: false,
      courtCases: false,
      guarantor: false,
      staffRoles: false,
      auditLog: false,
      stockAndBuyers: false,
      cropValueVsOutstanding: false,
      rateBroadcast: false,
      bestMarketToday: false,
      seasonClose: false,
    },
  },
  basic: {
    id: 'basic',
    monthlyPaise: 499_00,
    yearlyPaise: 4_999_00,
    limits: {
      staff: 1,
      activeFarmers: 25,
      crops: 1,
      courtCases: 5,
      idDocsPerFarmer: 2,
      marketSearchesPerDay: UNLIMITED,
      priceAlerts: 1,
      compareMarkets: 2,
      priceHistoryDays: 30,
    },
    features: {
      farmerOtpConfirmation: true,
      excelImport: true,
      dayClose: true,
      cashRegister: true,
      expenses: true,
      chequesAndNotes: true,
      courtCases: true,
      guarantor: true,
      staffRoles: false,
      auditLog: false,
      stockAndBuyers: false,
      cropValueVsOutstanding: false,
      rateBroadcast: false,
      bestMarketToday: false,
      seasonClose: false,
    },
  },
  premium: {
    id: 'premium',
    monthlyPaise: 999_00,
    yearlyPaise: 9_999_00,
    limits: {
      staff: 5,
      activeFarmers: 200,
      crops: UNLIMITED,
      courtCases: UNLIMITED,
      idDocsPerFarmer: UNLIMITED,
      marketSearchesPerDay: UNLIMITED,
      priceAlerts: UNLIMITED,
      compareMarkets: 5,
      priceHistoryDays: 365,
    },
    features: {
      farmerOtpConfirmation: true,
      excelImport: true,
      dayClose: true,
      cashRegister: true,
      expenses: true,
      chequesAndNotes: true,
      courtCases: true,
      guarantor: true,
      staffRoles: true,
      auditLog: true,
      stockAndBuyers: true,
      cropValueVsOutstanding: true,
      rateBroadcast: true,
      bestMarketToday: true,
      seasonClose: true,
    },
  },
};

/** Yearly add-ons, paise incl. GST. */
export const ADD_ONS = {
  extraFarmerPack: { pricePaise: 1_499_00, farmers: 100, plans: ['premium'] as PlanId[] },
  extraStaff: { pricePaise: 999_00, staff: 1, plans: ['basic', 'premium'] as PlanId[] },
} as const;

export const TRIAL_DAYS = 30; // new mandis get Premium for this long
export const GRACE_DAYS = 7; // after expiry, before read-only
export const LIMIT_WARNING_RATIO = 0.8;

export interface SubscriptionState {
  plan: PlanId;
  /** Paid plan valid until (ms since epoch). */
  validUntil?: number | null;
  /** Free Premium trial ends at (ms since epoch). */
  trialEndsAt?: number | null;
  addOns?: { extraFarmerPacks?: number; extraStaff?: number };
}

export type AccessMode = 'full' | 'grace' | 'readOnly';

/**
 * Which plan's limits apply right now, and whether the account is writable.
 * - An active trial gives Premium (a paid period bought during the trial starts after it).
 * - A paid plan past `validUntil` gets GRACE_DAYS of full access, then read-only
 *   on the paid plan's data (never deleted), with Free limits for new records.
 */
export function effectivePlan(sub: SubscriptionState, now: number): { plan: PlanId; mode: AccessMode } {
  if (sub.trialEndsAt && now < sub.trialEndsAt) {
    return { plan: 'premium', mode: 'full' };
  }
  if (sub.plan === 'free') return { plan: 'free', mode: 'full' };
  const until = sub.validUntil ?? 0;
  if (now <= until) return { plan: sub.plan, mode: 'full' };
  if (now <= until + GRACE_DAYS * DAY_MS) return { plan: sub.plan, mode: 'grace' };
  return { plan: 'free', mode: 'readOnly' };
}

/** Limits including purchased add-ons. */
export function limitsFor(sub: SubscriptionState, now: number): PlanLimits {
  const { plan } = effectivePlan(sub, now);
  const base = PLANS[plan].limits;
  const packs = plan === 'premium' ? sub.addOns?.extraFarmerPacks ?? 0 : 0;
  const staff = plan === 'free' ? 0 : sub.addOns?.extraStaff ?? 0;
  return {
    ...base,
    activeFarmers: base.activeFarmers + packs * ADD_ONS.extraFarmerPack.farmers,
    staff: base.staff + staff * ADD_ONS.extraStaff.staff,
  };
}

