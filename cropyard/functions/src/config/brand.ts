/**
 * Brand + seller details. Final name: CropYard (brand sheet in docs/NAMING.md).
 * Keep in sync with app/lib/core/config/brand.dart and the ARB files.
 */
export const BRAND = {
  name: 'CropYard',
  tagline: 'Your market yard, in your pocket.',
  /** Prefix printed on activation codes, e.g. CYRD-P12-7KQ4-X9MP. */
  codePrefix: 'CYRD',
} as const;

/** Seller printed on GST invoices (same details as atrivextech.com/impressum). */
export const SELLER = {
  legalName: 'Atrivex Technology Private Limited',
  address: 'Site No. 7, Bhuvaneshwari Layout B, Nagnathpura, Electronics City, Bengaluru 560100, Karnataka',
  gstin: '29ABFCA1297C1ZQ',
  /** GST state code of the seller (29 = Karnataka). Decides CGST+SGST vs IGST. */
  stateCode: '29',
  /** SAC code for the subscription service. Confirm with your CA before issuing invoices. */
  sac: 'TO_CONFIRM_WITH_CA',
  invoicePrefix: 'CYD',
} as const;
