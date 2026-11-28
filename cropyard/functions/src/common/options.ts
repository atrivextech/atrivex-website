import { defineBoolean, defineSecret } from 'firebase-functions/params';

/** Pepper for hashing activation codes: `firebase functions:secrets:set CODE_PEPPER`. */
export const CODE_PEPPER = defineSecret('CODE_PEPPER');

/** data.gov.in API key for Agmarknet prices: `firebase functions:secrets:set DATA_GOV_API_KEY`. */
export const DATA_GOV_API_KEY = defineSecret('DATA_GOV_API_KEY');

/**
 * App Check on every callable. Keep true in production. During early development you can set
 * ENFORCE_APP_CHECK=false in functions/.env.<project> (or register an App Check debug token).
 */
export const ENFORCE_APP_CHECK = defineBoolean('ENFORCE_APP_CHECK', { default: true });

export const CALLABLE = { enforceAppCheck: ENFORCE_APP_CHECK } as const;
