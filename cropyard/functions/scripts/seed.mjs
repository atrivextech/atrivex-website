// Uploads reference data to Firestore after the first deploy:
//   crop templates  ← ../data/crops/*.json      → cropTemplates/{id}
//   market master   ← ../data/markets/markets.json (if present) → markets/{id}
// Run with Application Default Credentials for the project:
//   gcloud auth application-default login
//   GCLOUD_PROJECT=<project-id> node scripts/seed.mjs
import { readdirSync, readFileSync, existsSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..', 'data');
initializeApp({ projectId: process.env.GCLOUD_PROJECT });
const db = getFirestore();

const cropsDir = join(root, 'crops');
for (const f of readdirSync(cropsDir).filter((f) => f.endsWith('.json'))) {
  const crop = JSON.parse(readFileSync(join(cropsDir, f), 'utf8'));
  await db.doc(`cropTemplates/${crop.id}`).set(crop);
  console.log('cropTemplates/' + crop.id);
}
const marketsFile = join(root, 'markets', 'markets.json');
if (existsSync(marketsFile)) {
  const markets = JSON.parse(readFileSync(marketsFile, 'utf8'));
  for (let i = 0; i < markets.length; i += 400) {
    const batch = db.batch();
    for (const m of markets.slice(i, i + 400)) batch.set(db.doc(`markets/${m.id}`), m, { merge: true });
    await batch.commit();
  }
  console.log(`markets: ${markets.length}`);
}
console.log('done');
