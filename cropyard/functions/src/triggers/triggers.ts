import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import { onDocumentCreated, onDocumentWritten } from 'firebase-functions/v2/firestore';

const isOpen = (d: FirebaseFirestore.DocumentData | undefined) => !!d && d.status !== 'closed';

/** Keeps mandis/{id}.counts.courtCases = number of open cases (security rules use it for the Basic limit of 5). */
export const onCourtCaseWritten = onDocumentWritten('mandis/{mandiId}/courtCases/{caseId}', async (event) => {
  const before = isOpen(event.data?.before.data());
  const after = isOpen(event.data?.after.data());
  if (before === after) return;
  await getFirestore()
    .doc(`mandis/${event.params.mandiId}`)
    .update({ 'counts.courtCases': FieldValue.increment(after ? 1 : -1) });
});

/** Premium "send today's rate": push the mandi's buying rate to every farmer linked to it. */
export const onRateBroadcast = onDocumentCreated('mandis/{mandiId}/rateBroadcasts/{id}', async (event) => {
  const data = event.data?.data();
  if (!data) return;
  const db = getFirestore();
  const mandiId = event.params.mandiId;
  const [mandi, access] = await Promise.all([db.doc(`mandis/${mandiId}`).get(), db.collection(`mandis/${mandiId}/farmerAccess`).get()]);
  const rupees = ((data.ratePerQuintalPaise as number) / 100).toLocaleString('en-IN', { style: 'currency', currency: 'INR', maximumFractionDigits: 0 });
  const title = `${mandi.get('name') ?? 'Mandi'}: ${data.cropName ?? data.cropId ?? ''} ${data.grade ?? ''}`.trim();
  for (const a of access.docs) {
    const user = await db.doc(`users/${a.id}`).get();
    const tokens = (user.get('fcmTokens') as string[] | undefined) ?? [];
    if (!tokens.length) continue;
    await getMessaging().sendEachForMulticast({
      tokens,
      notification: { title, body: `${rupees} / qtl` },
      data: { kind: 'rateBroadcast', mandiId },
      android: { notification: { channelId: 'rates' } },
    });
  }
});
