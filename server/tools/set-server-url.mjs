// Writes config/server {url, version, at} so the app finds the server by
// itself (guide v1.14). Run by the workflow with the admin service account in
// $SA_FILE; uses the server's own code, no outside libraries.
import { readFileSync } from 'node:fs';
import { Firestore } from '../src/firestore.js';
import { serviceAccountTokens } from '../src/google.js';

const sa = JSON.parse(readFileSync(process.env.SA_FILE, 'utf8'));
const db = new Firestore({ projectId: sa.project_id, accessToken: serviceAccountTokens(sa) });
await db.set('config/server', { url: process.env.SERVER_URL, version: process.env.APP_VERSION ?? '', at: new Date() });
console.log(`config/server → ${process.env.SERVER_URL}`);
