import { getFirestore } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import * as logger from 'firebase-functions/logger';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { addDays, istDayKey } from '../common/time';
import { DAY_MS } from '../config/plans';
import { t, type MessageKey } from './messages';

interface Recipient {
  uid: string;
  locale: string;
  tokens: string[];
}

/** Owners and managers of a mandi, with their language and device tokens. */
async function recipients(mandiId: string): Promise<Recipient[]> {
  const db = getFirestore();
  const members = await db.collection(`mandis/${mandiId}/members`).where('role', 'in', ['owner', 'manager']).get();
  const users = await Promise.all(members.docs.map((m) => db.doc(`users/${m.id}`).get()));
  return users
    .filter((u) => u.exists)
    .map((u) => ({ uid: u.id, locale: (u.get('locale') as string) ?? 'en', tokens: (u.get('fcmTokens') as string[]) ?? [] }))
    .filter((r) => r.tokens.length > 0);
}

async function notify(mandiId: string, key: MessageKey, body: string, data: Record<string, string>, vars = {}) {
  const db = getFirestore();
  for (const r of await recipients(mandiId)) {
    const res = await getMessaging().sendEachForMulticast({
      tokens: r.tokens,
      notification: { title: t(key, r.locale, vars), body },
      data: { mandiId, kind: key, ...data },
      android: { priority: 'high', notification: { channelId: 'reminders' } },
    });
    const dead = res.responses
      .map((x, i) => (!x.success && x.error?.code === 'messaging/registration-token-not-registered' ? r.tokens[i] : null))
      .filter((x): x is string => x !== null);
    if (dead.length) {
      await db.doc(`users/${r.uid}`).update({ fcmTokens: r.tokens.filter((tk) => !dead.includes(tk)) });
    }
  }
}

/**
 * Every morning at 07:00 IST:
 *  - court hearings tomorrow and in 7 days
 *  - security cheques / promissory notes dated today
 *  - plans ending in 30, 7, 1 days and today
 */
export const dailyReminders = onSchedule({ schedule: '0 7 * * *', timeZone: 'Asia/Kolkata', timeoutSeconds: 540 }, async () => {
  const db = getFirestore();
  const today = istDayKey(Date.now());
  const tomorrow = addDays(today, 1);
  const inWeek = addDays(today, 7);
  let sent = 0;

  const hearings = await db
    .collectionGroup('courtCases')
    .where('status', '==', 'open')
    .where('nextHearingDate', 'in', [tomorrow, inWeek])
    .get();
  for (const c of hearings.docs) {
    const mandiId = c.ref.parent.parent!.id;
    const key: MessageKey = c.get('nextHearingDate') === tomorrow ? 'hearingTomorrow' : 'hearingInWeek';
    const body = [c.get('farmerName'), c.get('court'), c.get('caseNumber') ?? c.get('cnr')].filter(Boolean).join(' · ');
    await notify(mandiId, key, body, { caseId: c.id });
    sent++;
  }

  const cheques = await db.collectionGroup('cheques').where('status', '==', 'pending').where('date', '==', today).get();
  for (const c of cheques.docs) {
    const mandiId = c.ref.parent.parent!.id;
    const amount = ((c.get('amountPaise') as number) / 100).toLocaleString('en-IN', { style: 'currency', currency: 'INR' });
    await notify(mandiId, 'chequeToday', `${c.get('farmerName') ?? ''} · ${amount} · ${c.get('bank') ?? ''}`, { chequeId: c.id });
    sent++;
  }

  // Midnight IST of `today`, as epoch ms.
  const startOfToday = Date.parse(`${today}T00:00:00+05:30`);
  for (const n of [30, 7, 1, 0]) {
    const from = startOfToday + n * DAY_MS;
    const mandis = await db
      .collection('mandis')
      .where('subscription.validUntil', '>=', from)
      .where('subscription.validUntil', '<', from + DAY_MS)
      .get();
    for (const m of mandis.docs) {
      await notify(m.id, n === 0 ? 'planEndsToday' : 'planEndsInDays', '', { daysLeft: String(n) }, { n });
      sent++;
    }
  }

  logger.info('daily reminders', { today, sent });
});
