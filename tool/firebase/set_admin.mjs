// Adds one e-mail to config/roles.admins (creating the document the first
// time), so its owner sees the administration panel. With --only, that
// e-mail becomes the one and only administrator (everyone else removed).
// Run by .github/workflows/admin.yml with the Firebase service account.
import { readFileSync } from 'node:fs';
import { initializeApp, applicationDefault } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';

const email = readFileSync(process.argv[2], 'utf8').trim().toLowerCase();
if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) {
  console.error('::error::Not an e-mail address');
  process.exit(1);
}
initializeApp({ credential: applicationDefault(), projectId: 'nour-platform-e7522' });
const db = getFirestore();
const ref = db.doc('config/roles');
await db.runTransaction(async (tx) => {
  const snap = await tx.get(ref);
  const data = snap.exists ? snap.data() : {};
  tx.set(ref, {
    admins: process.argv[3] === '--only' ? [email] : FieldValue.arrayUnion(email),
    ...(data.teachers ? {} : { teachers: {} }),
    ...(data.directors ? {} : { directors: [] }),
  }, { merge: true });
});
const after = (await ref.get()).data();
console.log(`Admins now: ${after.admins.length}. The new one is in.`);
