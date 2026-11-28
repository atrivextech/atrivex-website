import { createHash, randomInt } from 'node:crypto';
import { BRAND } from '../config/brand';
import type { PlanId } from '../config/plans';

/** No 0/O, 1/I/L — avoids misreading codes sent over WhatsApp or read out on the phone. */
export const CODE_ALPHABET = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';
const RANDOM_LENGTH = 8;

const PLAN_LETTER: Record<Exclude<PlanId, 'free'>, string> = { basic: 'B', premium: 'P' };
const LETTER_PLAN: Record<string, Exclude<PlanId, 'free'>> = { B: 'basic', P: 'premium' };

export const SELLABLE: ReadonlyArray<{ plan: Exclude<PlanId, 'free'>; months: number }> = [
  { plan: 'basic', months: 1 },
  { plan: 'basic', months: 12 },
  { plan: 'premium', months: 1 },
  { plan: 'premium', months: 12 },
];

export interface ParsedCode {
  /** Canonical form, e.g. CYRD-P12-7KQ4-X9MP */
  code: string;
  plan: Exclude<PlanId, 'free'>;
  months: number;
}

/** Generate a new code, e.g. CYRD-P12-7KQ4-X9MP. */
export function generateCode(plan: Exclude<PlanId, 'free'>, months: number): string {
  if (!SELLABLE.some((s) => s.plan === plan && s.months === months)) {
    throw new Error(`Not a sellable plan/duration: ${plan}/${months}`);
  }
  let random = '';
  for (let i = 0; i < RANDOM_LENGTH; i++) random += CODE_ALPHABET[randomInt(CODE_ALPHABET.length)];
  const mm = String(months).padStart(2, '0');
  return `${BRAND.codePrefix}-${PLAN_LETTER[plan]}${mm}-${random.slice(0, 4)}-${random.slice(4)}`;
}

/**
 * Accepts what a user types ("cyrd p12 7kq4x9mp", "CYRD-P12-7KQ4-X9MP", …) and returns the
 * canonical code with its plan and months, or null if it can't be a valid code.
 */
export function parseCode(input: string): ParsedCode | null {
  const compact = (input ?? '').toUpperCase().replace(/[\s-]/g, '');
  const prefix = BRAND.codePrefix;
  if (!compact.startsWith(prefix)) return null;
  const rest = compact.slice(prefix.length); // e.g. P127KQ4X9MP
  const m = /^([BP])(\d{2})([A-Z0-9]{8})$/.exec(rest);
  if (!m) return null;
  const [, letter, mm, random] = m;
  if (![...random].every((c) => CODE_ALPHABET.includes(c))) return null;
  const plan = LETTER_PLAN[letter];
  const months = Number(mm);
  if (!SELLABLE.some((s) => s.plan === plan && s.months === months)) return null;
  return { code: `${prefix}-${letter}${mm}-${random.slice(0, 4)}-${random.slice(4)}`, plan, months };
}

/** Codes are stored only as this hash, so a database leak exposes no usable codes. */
export function hashCode(canonicalCode: string, pepper: string): string {
  if (!pepper) throw new Error('CODE_PEPPER is not set');
  return createHash('sha256').update(`${pepper}:${canonicalCode}`).digest('hex');
}
