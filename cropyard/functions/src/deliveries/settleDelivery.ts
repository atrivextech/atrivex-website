import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { requireAuth, requireMember, requireString } from '../common/auth';
import { CALLABLE } from '../common/options';
import { istDayKey } from '../common/time';
import { PLANS, effectivePlan, type SubscriptionState } from '../config/plans';
import { writeEntry } from '../ledger/writeEntry';
import { SettlementError, computeSettlement, type DeductionRule, type DeliveryLineInput } from './settlement';

interface Input {
  mandiId: string;
  deliveryId: string;
  /** Phone-generated id so a retry never settles twice. */
  clientEntryId: string;
}

/**
 * Settles a delivery: recomputes the bill on the server from the delivery's lines and the mandi's
 * deduction rules, credits the farmer (CROP_SETTLEMENT) and locks the delivery.
 * On Premium it also adds the produce to godown stock.
 */
export const settleDelivery = onCall<Input>(CALLABLE, async (req) => {
  const uid = requireAuth(req);
  const mandiId = requireString(req.data?.mandiId, 'mandiId', 64);
  const deliveryId = requireString(req.data?.deliveryId, 'deliveryId', 64);
  const clientEntryId = requireString(req.data?.clientEntryId, 'clientEntryId', 64);
  if (!/^[A-Za-z0-9_-]{8,64}$/.test(clientEntryId)) throw new HttpsError('invalid-argument', 'Bad clientEntryId.');
  const member = await requireMember(mandiId, uid);

  const db = getFirestore();
  const mandiRef = db.doc(`mandis/${mandiId}`);
  const deliveryRef = mandiRef.collection('deliveries').doc(deliveryId);
  const today = istDayKey(Date.now());

  return db.runTransaction(async (tx) => {
    const [mandi, delivery, dayClose] = await Promise.all([
      tx.get(mandiRef),
      tx.get(deliveryRef),
      tx.get(mandiRef.collection('dayClose').doc(today)),
    ]);
    if (!mandi.exists || !delivery.exists) throw new HttpsError('not-found', 'Delivery not found.');
    if (delivery.get('settlementEntryId')) {
      return { entryId: delivery.get('settlementEntryId') as string, netAmountPaise: delivery.get('netAmountPaise') as number, duplicate: true };
    }
    const { plan, mode } = effectivePlan(mandi.get('subscription') as SubscriptionState, Date.now());
    if (mode === 'readOnly') throw new HttpsError('failed-precondition', 'PLAN_EXPIRED');
    if (dayClose.exists) throw new HttpsError('failed-precondition', 'DAY_CLOSED');

    const farmerId = delivery.get('farmerId') as string;
    const farmerRef = mandiRef.collection('farmers').doc(farmerId);
    const farmer = await tx.get(farmerRef);
    if (!farmer.exists) throw new HttpsError('not-found', 'Farmer not found.');

    let bill;
    try {
      bill = computeSettlement(
        delivery.get('lines') as DeliveryLineInput[],
        ((mandi.get('settings.deductions') as DeductionRule[] | undefined) ?? []),
      );
    } catch (e) {
      if (e instanceof SettlementError) throw new HttpsError('invalid-argument', e.message);
      throw e;
    }

    const entryRef = mandiRef.collection('ledger').doc(clientEntryId);
    let balanceAfterPaise = (farmer.get('balancePaise') as number) ?? 0;
    if (bill.netAmountPaise > 0) {
      balanceAfterPaise = writeEntry(tx, {
        farmerRef,
        entryRef,
        farmerId,
        balanceBeforePaise: balanceAfterPaise,
        type: 'CROP_SETTLEMENT',
        direction: 'credit',
        amountPaise: bill.netAmountPaise,
        mode: 'crop',
        dayKey: today,
        note: `Patti ${deliveryId.slice(0, 6)}`,
        deliveryId,
        ackPending: false,
        createdBy: uid,
        createdByRole: member.role,
      });
    }

    tx.update(deliveryRef, {
      lines: bill.lines,
      totalBags: bill.totalBags,
      totalNetGrams: bill.totalNetGrams,
      grossAmountPaise: bill.grossAmountPaise,
      deductions: bill.deductions,
      totalDeductionsPaise: bill.totalDeductionsPaise,
      netAmountPaise: bill.netAmountPaise,
      settlementEntryId: entryRef.id,
      settledDayKey: today,
      settledBy: uid,
      settledAt: FieldValue.serverTimestamp(),
      balanceAfterPaise,
    });

    if (PLANS[plan].features.stockAndBuyers) {
      const cropId = (delivery.get('cropId') as string) ?? 'crop';
      for (const line of bill.lines) {
        tx.set(
          mandiRef.collection('stock').doc(`${cropId}__${line.grade}`),
          { cropId, grade: line.grade, bags: FieldValue.increment(line.bags), netGrams: FieldValue.increment(line.netGrams), updatedAt: FieldValue.serverTimestamp() },
          { merge: true },
        );
      }
    }
    return { entryId: entryRef.id, netAmountPaise: bill.netAmountPaise, balanceAfterPaise, duplicate: false };
  });
});
