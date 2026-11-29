// Starts the server (guide v1.14). Settings come from the environment; the
// keys are written to .env on the server by the «server» workflow only.
import { createServer } from 'node:http';
import { readFileSync } from 'node:fs';
import { createApp } from './app.js';
import { bunnyClient } from './bunny.js';
import { Firestore } from './firestore.js';
import { serviceAccountTokens } from './google.js';
import { googleKeySource, verifyFirebaseToken } from './jwt.js';
import { modelClient } from './tutor.js';

const env = process.env;
const projectId = env.FIREBASE_PROJECT_ID || 'nour-platform-e7522';
const sa = JSON.parse(readFileSync(env.SERVICE_ACCOUNT_FILE || '/run/secrets/noon-server.json', 'utf8'));

const keyFor = googleKeySource();
const db = new Firestore({ projectId, accessToken: serviceAccountTokens(sa) });

const app = createApp({
  version: env.APP_VERSION || 'dev',
  db,
  verify: (token) => verifyFirebaseToken(token, { projectId, keyFor }),
  ask: modelClient({
    provider: env.AI_PROVIDER || 'deepseek',
    apiKey: env.AI_API_KEY || '',
    model: env.AI_MODEL || '',
    baseUrl: env.AI_BASE_URL || '',
    thinking: env.AI_THINKING || '',
  }),
  bunny: bunnyClient({
    streamLibrary: env.BUNNY_STREAM_LIBRARY,
    streamKey: env.BUNNY_STREAM_KEY,
    streamTokenKey: env.BUNNY_STREAM_TOKEN_KEY,
    storageZone: env.BUNNY_STORAGE_ZONE,
    storageKey: env.BUNNY_STORAGE_KEY,
    storageHost: env.BUNNY_STORAGE_HOST,
  }),
  allowedOrigins: (env.ALLOWED_ORIGINS || `https://${projectId}.web.app,https://${projectId}.firebaseapp.com`)
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean),
  log: (m) => console.error(new Date().toISOString(), m),
});

const port = Number(env.PORT || 8080);
const server = createServer(app);
server.requestTimeout = 120_000;
server.headersTimeout = 15_000;
server.listen(port, () => console.log(`noon server ${env.APP_VERSION || 'dev'} on :${port}`));

for (const sig of ['SIGTERM', 'SIGINT']) {
  process.on(sig, () => server.close(() => process.exit(0)));
}
