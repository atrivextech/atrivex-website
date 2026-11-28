import { SELLER } from './brand';

export const GST_RATE_PERCENT = 18;

export interface GstBreakup {
  totalPaise: number;
  taxablePaise: number;
  gstPaise: number;
  cgstPaise: number;
  sgstPaise: number;
  igstPaise: number;
  intraState: boolean;
}

/**
 * Split a GST-INCLUSIVE price into taxable value and tax, in whole paise.
 * Intra-state (buyer in the seller's state, Karnataka) → CGST + SGST; otherwise IGST.
 * An odd paisa from halving goes to SGST so CGST + SGST always equals the GST.
 */
export function gstFromInclusive(totalPaise: number, buyerStateCode: string | null | undefined): GstBreakup {
  if (!Number.isInteger(totalPaise) || totalPaise < 0) {
    throw new Error('totalPaise must be a non-negative integer');
  }
  const taxablePaise = Math.round((totalPaise * 100) / (100 + GST_RATE_PERCENT));
  const gstPaise = totalPaise - taxablePaise;
  const intraState = !buyerStateCode || buyerStateCode === SELLER.stateCode;
  if (intraState) {
    const cgstPaise = Math.floor(gstPaise / 2);
    return { totalPaise, taxablePaise, gstPaise, cgstPaise, sgstPaise: gstPaise - cgstPaise, igstPaise: 0, intraState };
  }
  return { totalPaise, taxablePaise, gstPaise, cgstPaise: 0, sgstPaise: 0, igstPaise: gstPaise, intraState };
}

/** First two digits of a GSTIN are the state code. */
export function stateCodeFromGstin(gstin: string | null | undefined): string | null {
  if (!gstin || !/^\d{2}[A-Z0-9]{13}$/i.test(gstin.trim())) return null;
  return gstin.trim().slice(0, 2);
}
