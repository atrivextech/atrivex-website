import { FieldValue, type DocumentReference, type Transaction } from 'firebase-admin/firestore';
import type { EntryType } from './interest';

export interface EntryWrite {
  farmerRef: DocumentReference;
  entryRef: DocumentReference;
  farmerId: string;
  /** Farmer's balance before this entry (paise; positive = farmer owes the mandi). */
  balanceBeforePaise: number;
  type: EntryType;
  direction: 'debit' | 'credit';
  amountPaise: number;
  mode: 'cash' | 'bank' | 'upi' | 'crop';
  dayKey: string;
  note?: string | null;
  refEntryId?: string | null;
  deliveryId?: string | null;
  ackPending: boolean;
  createdBy: string;
  createdByRole: string;
}

/**
 * The single place that appends to the ledger and moves a farmer's balance.
 * Must be called inside a transaction, after all of the transaction's reads.
 */
export function writeEntry(tx: Transaction, w: EntryWrite): number {
  const balanceAfterPaise = w.balanceBeforePaise + (w.direction === 'debit' ? w.amountPaise : -w.amountPaise);
  tx.set(w.entryRef, {
    farmerId: w.farmerId,
    type: w.type,
    direction: w.direction,
    amountPaise: w.amountPaise,
    mode: w.mode,
    dayKey: w.dayKey,
    note: w.note?.slice(0, 300) ?? null,
    refEntryId: w.refEntryId ?? null,
    deliveryId: w.deliveryId ?? null,
    ack: { status: w.ackPending ? 'pending' : 'notRequired' },
    balanceAfterPaise,
    createdBy: w.createdBy,
    createdByRole: w.createdByRole,
    createdAt: FieldValue.serverTimestamp(),
  });
  tx.update(w.farmerRef, { balancePaise: balanceAfterPaise, lastEntryAt: FieldValue.serverTimestamp() });
  return balanceAfterPaise;
}
