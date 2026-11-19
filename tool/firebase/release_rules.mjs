// Publishes firestore.rules with the Admin SDK (works with the default
// Firebase service account, unlike `firebase deploy`, which also needs
// Service Usage permission).
import { readFileSync } from 'node:fs';
import { initializeApp, applicationDefault } from 'firebase-admin/app';
import { getSecurityRules } from 'firebase-admin/security-rules';

initializeApp({ credential: applicationDefault(), projectId: 'nour-platform-e7522' });
const source = readFileSync(process.argv[2] ?? 'firestore.rules', 'utf8');
const ruleset = await getSecurityRules().releaseFirestoreRulesetFromSource(source);
console.log('released rules:', ruleset.name);
