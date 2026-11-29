import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { generateKeyPairSync } from 'node:crypto';
import { createApp } from '../src/app.js';
import { decodeFields, encodeFields } from '../src/values.js';
import { AuthError, signRs256, verifyFirebaseToken } from '../src/jwt.js';
import { examRunning, roleOf, subjectKeyOf, tierFor, dayKey } from '../src/access.js';
import { buildSystem, modelClient, normalize, pickNotes } from '../src/tutor.js';
import { embedUrl, tusSignature } from '../src/bunny.js';
import { serviceAccountTokens } from '../src/google.js';
import { Firestore } from '../src/firestore.js';

const PROJECT = 'nour-platform-e7522';
const NOW = new Date('2026-12-01T10:00:00Z');
const { publicKey, privateKey } = generateKeyPairSync('rsa', { modulusLength: 2048 });
const pem = privateKey.export({ type: 'pkcs8', format: 'pem' });

function idToken(claims = {}, header = { kid: 'k1' }) {
  const t = Math.floor(NOW.getTime() / 1000);
  return signRs256(
    { aud: PROJECT, iss: `https://securetoken.google.com/${PROJECT}`, iat: t - 10, exp: t + 3600, sub: 'u1', email: 'student@x.com', ...claims },
    pem,
    header,
  );
}
const verify = (tok) => verifyFirebaseToken(tok, { projectId: PROJECT, keyFor: async (kid) => (kid === 'k1' ? publicKey : null), now: () => NOW.getTime() });

// ─────────────── units ───────────────

test('firestore values round-trip', () => {
  const d = { a: 1, b: 1.5, s: 'نص', t: new Date('2026-01-01T00:00:00Z'), l: [1, 'x'], m: { k: true }, n: null };
  assert.deepEqual(decodeFields(encodeFields(d)), d);
});

test('ID tokens: good, forged, other project, expired', async () => {
  assert.equal((await verify(idToken())).uid, 'u1');
  const other = generateKeyPairSync('rsa', { modulusLength: 2048 }).privateKey.export({ type: 'pkcs8', format: 'pem' });
  const forged = signRs256({ aud: PROJECT, iss: `https://securetoken.google.com/${PROJECT}`, iat: 1, exp: 9e9, sub: 'x' }, other, { kid: 'k1' });
  await assert.rejects(verify(forged), AuthError);
  await assert.rejects(verify(idToken({ aud: 'someone-else' })), /wrong project/);
  await assert.rejects(verify(idToken({ exp: Math.floor(NOW.getTime() / 1000) - 4000 })), /expired/);
  await assert.rejects(verify(idToken({}, { kid: 'nope' })), /unknown signing key/);
  await assert.rejects(verify('a.b'), /malformed/);
});

test('roles, subscriptions and the exam lock', () => {
  const roles = { admins: ['Nour@X.com'], teachers: { 'T@x.com': 'math' }, directors: ['d@x.com'] };
  assert.deepEqual(roleOf('nour@x.com', roles), { role: 'admin' });
  assert.deepEqual(roleOf('t@x.com', roles), { role: 'teacher', subjectKey: 'math' });
  assert.deepEqual(roleOf('s@x.com', roles), { role: 'student' });
  assert.equal(subjectKeyOf('intensive-math'), 'math');

  const sub = (o) => ({ trackId: 'intensive', subjectIds: [], tier: 'standard', startsAt: new Date('2026-11-01'), endsAt: new Date('2026-12-30'), frozen: false, ...o });
  assert.equal(tierFor([sub()], 'intensive-math', NOW), 'standard');
  assert.equal(tierFor([sub(), sub({ tier: 'premium', subjectIds: ['intensive-math'] })], 'intensive-math', NOW), 'premium');
  assert.equal(tierFor([sub({ frozen: true })], 'intensive-math', NOW), null);
  assert.equal(tierFor([sub({ endsAt: new Date('2026-11-30') })], 'intensive-math', NOW), null);
  assert.equal(tierFor([sub({ subjectIds: ['intensive-physics'] })], 'intensive-math', NOW), null);
  assert.equal(tierFor([sub()], 'full-math', NOW), null);

  const exam = { trackId: 'intensive', startsAt: new Date('2026-12-01T09:30:00Z'), minutes: 60 };
  assert.equal(examRunning([exam], 'intensive', NOW), true);
  assert.equal(examRunning([exam], 'full', NOW), false);
  assert.equal(examRunning([{ ...exam, minutes: 20 }], 'intensive', NOW), false);
  assert.equal(dayKey(new Date('2026-12-01T22:30:00Z')), '2026-12-02');
});

test('the tutor picks the teacher notes that match the question', () => {
  assert.equal(normalize('إِشْتِقاقٌ'), 'اشتقاق');
  const notes = [
    { title: 'النهايات', body: 'نحلل البسط والمقام عندما تظهر 0/0' },
    { title: 'التكامل بالتجزئة', body: 'نختار u و dv' },
    { title: 'الاحتمالات', body: 'عدد الحالات الملائمة' },
  ];
  const picked = pickNotes(notes, 'كيف أحسب نهاية فيها 0/0 بالنهايات؟');
  assert.equal(picked[0].title, 'النهايات');
  assert.equal(pickNotes(notes, 'سؤال عن الطقس').length, 0);
  const sys = buildSystem({ subjectTitle: 'الرياضيات', teacherName: 'أ. نور', style: { instructions: 'نادِ الطالب يا بطل', examples: [{ q: 'س', a: 'ج' }] } });
  assert.match(sys, /يا بطل/);
  assert.match(sys, /\(a\)\/\(b\)/);
});

test('bunny signatures are sha256 of the documented strings', () => {
  assert.equal(tusSignature({ libraryId: '1', apiKey: 'k', expires: 2, videoId: 'v' }).length, 64);
  assert.match(embedUrl({ libraryId: '7', tokenKey: 't', videoId: 'v', expires: 99 }), /^https:\/\/iframe\.mediadelivery\.net\/embed\/7\/v\?token=[0-9a-f]{64}&expires=99$/);
});

test('service account token and firestore REST calls', async () => {
  const calls = [];
  const fetchImpl = async (url, init = {}) => {
    calls.push({ url, init });
    if (url.includes('oauth2')) return new Response(JSON.stringify({ access_token: 'AT', expires_in: 3600 }));
    if (url.endsWith('/config/roles')) return new Response(JSON.stringify({ name: 'x/config/roles', fields: encodeFields({ admins: ['a@x.com'] }) }));
    if (url.endsWith(':runQuery')) return new Response(JSON.stringify([{ document: { name: 'p/subscriptions/s1', fields: encodeFields({ userId: 'u1' }) } }, { readTime: 'x' }]));
    if (url.endsWith(':commit')) return new Response('{}');
    return new Response('not found', { status: 404 });
  };
  const tokens = serviceAccountTokens({ client_email: 'noon-server@x', private_key: pem }, { fetchImpl });
  const db = new Firestore({ projectId: PROJECT, accessToken: tokens, fetchImpl });
  assert.deepEqual((await db.get('config/roles')).data, { admins: ['a@x.com'] });
  assert.equal(await db.get('nothing/here'), null);
  assert.equal((await db.query('subscriptions', [['userId', '==', 'u1']]))[0].id, 's1');
  await db.increment('users/u1/usage/2026-12-01', 'tutor', 1, { day: '2026-12-01' });
  const commit = JSON.parse(calls.at(-1).init.body);
  assert.equal(commit.writes[0].updateTransforms[0].increment.integerValue, '1');
  assert.equal(calls.filter((c) => c.url.includes('oauth2')).length, 1, 'the access token is cached');
  assert.equal(calls[1].init.headers.authorization, 'Bearer AT');
});

// ─────────────── the HTTP app with fakes ───────────────

function fakeDb(docs) {
  const store = new Map(Object.entries(docs));
  return {
    store,
    async get(path) {
      return store.has(path) ? { id: path.split('/').pop(), data: store.get(path) } : null;
    },
    async list(col) {
      return [...store.entries()].filter(([p]) => p.startsWith(`${col}/`) && p.split('/').length === col.split('/').length + 1).map(([p, data]) => ({ id: p, data }));
    },
    async query(col, where) {
      return (await this.list(col)).filter((d) => where.every(([f, , v]) => d.data[f] === v));
    },
    async add(col, data) {
      const id = `f${store.size}`;
      store.set(`${col}/${id}`, data);
      return { id, data };
    },
    async increment(path, field, by, extra) {
      const d = { ...(store.get(path) ?? {}), ...extra };
      d[field] = (d[field] ?? 0) + by;
      store.set(path, d);
    },
  };
}

const subject = {
  title: 'الرياضيات',
  teacherName: 'أ. نور الدين',
  sections: [{ id: 's0', title: 'التحليل', units: [{ id: 'u0', title: 'النهايات', lessons: [
    { id: 'l0', title: 'مقدمة', videoId: 'vid-free', isFree: true },
    { id: 'l1', title: 'النهايات', videoId: 'vid-1' },
    { id: 'l2', title: 'بلا فيديو' },
  ] }] }],
};

async function serve(overrides = {}) {
  const db = fakeDb({
    'config/roles': { admins: ['nour@x.com'], teachers: { 'teacher@x.com': 'math' } },
    'subjects/intensive-math': subject,
    'subjects/intensive-physics': { ...subject, title: 'الفيزياء' },
    'brain/math': { instructions: 'نادِ الطالب يا بطل' },
    'brain/math/notes/n1': { title: 'النهايات', body: 'نحلل عند 0/0' },
    'subscriptions/s1': { userId: 'paid', trackId: 'intensive', subjectIds: [], tier: 'standard', startsAt: new Date('2026-11-01'), endsAt: new Date('2026-12-30'), frozen: false },
    ...(overrides.docs ?? {}),
  });
  const asked = [];
  const app = createApp({
    db,
    verify,
    now: () => NOW,
    ask: overrides.noAi ? null : async (system, user) => {
      asked.push({ system, user });
      return 'جواب تجريبي';
    },
    bunny: {
      hasStream: true,
      hasStorage: true,
      uploads: [],
      async createVideo() { return 'new-guid'; },
      uploadTicket: (videoId, expires) => ({ videoId, expires, signature: 'sig' }),
      playUrl: (videoId, expires) => `https://play/${videoId}?e=${expires}`,
      async putFile(path, bytes) { this.uploads.push({ path, size: bytes.length }); },
    },
    allowedOrigins: ['https://nour-platform-e7522.web.app'],
  });
  const server = createServer(app);
  await new Promise((r) => server.listen(0, r));
  const base = `http://127.0.0.1:${server.address().port}`;
  const call = async (method, path, { as, body, headers = {}, raw } = {}) => {
    const h = { ...headers };
    if (as) h.authorization = `Bearer ${idToken(as)}`;
    if (body) h['content-type'] = 'application/json';
    const res = await fetch(base + path, { method, headers: h, body: raw ?? (body ? JSON.stringify(body) : undefined) });
    return { status: res.status, body: await res.json().catch(() => null), headers: res.headers };
  };
  return { call, db, asked, close: () => new Promise((r) => server.close(r)) };
}

const student = { sub: 'free', email: 'free@x.com' };
const paid = { sub: 'paid', email: 'paid@x.com' };
const teacher = { sub: 't1', email: 'teacher@x.com' };

test('health and unknown routes', async () => {
  const s = await serve();
  try {
    const h = await s.call('GET', '/health');
    assert.equal(h.status, 200);
    assert.equal(h.body.ok, true);
    assert.equal((await s.call('GET', '/nope')).status, 404);
    assert.equal((await s.call('POST', '/tutor/ask', { body: { subjectId: 'intensive-math', question: 'سؤال' } })).status, 401);
  } finally {
    await s.close();
  }
});

test('tutor: subscription, teacher style and notes, daily limit, exam lock', async () => {
  const s = await serve();
  try {
    const q = { subjectId: 'intensive-math', question: 'كيف أحسب النهايات عند 0/0؟' };
    assert.equal((await s.call('POST', '/tutor/ask', { as: student, body: q })).body.error, 'no_subscription');

    const ok = await s.call('POST', '/tutor/ask', { as: paid, body: q });
    assert.equal(ok.status, 200);
    assert.equal(ok.body.answer, 'جواب تجريبي');
    assert.equal(ok.body.left, 14);
    assert.match(s.asked[0].system, /يا بطل/);
    assert.match(s.asked[0].user, /نحلل عند 0\/0/);

    s.db.store.set('users/paid/usage/2026-12-01', { tutor: 15 });
    assert.equal((await s.call('POST', '/tutor/ask', { as: paid, body: q })).body.error, 'daily_limit');

    s.db.store.set('users/paid/usage/2026-12-01', { tutor: 0 });
    s.db.store.set('bigExams/e1', { trackId: 'intensive', startsAt: new Date('2026-12-01T09:50:00Z'), minutes: 60 });
    assert.equal((await s.call('POST', '/tutor/ask', { as: paid, body: q })).status, 423);

    assert.equal((await s.call('POST', '/tutor/ask', { as: teacher, body: q })).status, 200, 'teachers try their own tutor');
    assert.equal((await s.call('POST', '/tutor/ask', { as: teacher, body: { ...q, subjectId: 'intensive-physics' } })).status, 403);
    assert.equal((await s.call('POST', '/tutor/ask', { as: paid, body: { ...q, subjectId: '../x' } })).status, 400);
  } finally {
    await s.close();
  }
});

test('tutor without a model key says so', async () => {
  const s = await serve({ noAi: true });
  try {
    const r = await s.call('POST', '/tutor/ask', { as: paid, body: { subjectId: 'intensive-math', question: 'سؤال؟' } });
    assert.equal(r.status, 503);
    assert.equal(r.body.error, 'tutor_not_ready');
  } finally {
    await s.close();
  }
});

test('videos: free lessons, subscribers, and teachers only create in their subject', async () => {
  const s = await serve();
  try {
    const play = (as, lessonId) => s.call('POST', '/videos/play', { as, body: { subjectId: 'intensive-math', lessonId } });
    assert.equal((await play(student, 'l0')).status, 200);
    assert.equal((await play(student, 'l1')).body.error, 'no_subscription');
    assert.match((await play(paid, 'l1')).body.url, /vid-1/);
    assert.equal((await play(paid, 'l2')).body.error, 'no_video');
    assert.equal((await play(paid, 'zz')).status, 404);

    const create = (as, subjectId) => s.call('POST', '/videos/create', { as, body: { subjectId, title: 'درس' } });
    assert.equal((await create(teacher, 'intensive-math')).body.videoId, 'new-guid');
    assert.equal((await create(teacher, 'intensive-physics')).status, 403);
    assert.equal((await create(paid, 'intensive-math')).status, 403);
  } finally {
    await s.close();
  }
});

test('files: teachers upload allowed types to their subject, recorded in Firestore', async () => {
  const s = await serve();
  try {
    const up = (as, kind, type, bytes = Buffer.from('%PDF-1.4 test')) =>
      s.call('POST', `/files/upload?subject=math&kind=${kind}`, { as, raw: bytes, headers: { 'content-type': type, 'x-file-name': encodeURIComponent('نوطة النهايات.pdf') } });
    const ok = await up(teacher, 'pdf', 'application/pdf');
    assert.equal(ok.status, 200);
    assert.match(ok.body.path, /^brain\/math\/pdf\/\d+-[0-9a-f]{12}\.pdf$/);
    const rec = [...s.db.store.entries()].find(([p]) => p.startsWith('brain/math/files/'))[1];
    assert.equal(rec.name, 'نوطة النهايات.pdf');
    assert.equal(rec.byEmail, 'teacher@x.com');
    assert.equal((await up(teacher, 'pdf', 'application/x-msdownload')).status, 415);
    assert.equal((await up(teacher, 'virus', 'application/pdf')).status, 400);
    assert.equal((await up(paid, 'pdf', 'application/pdf')).status, 403);
    const big = await up(teacher, 'image', 'image/png', Buffer.alloc(16 * 1024 * 1024));
    assert.equal(big.status, 413);
  } finally {
    await s.close();
  }
});

test('CORS only for the platform website', async () => {
  const s = await serve();
  try {
    const good = await s.call('GET', '/health', { headers: { origin: 'https://nour-platform-e7522.web.app' } });
    assert.equal(good.headers.get('access-control-allow-origin'), 'https://nour-platform-e7522.web.app');
    const bad = await s.call('GET', '/health', { headers: { origin: 'https://evil.example' } });
    assert.equal(bad.headers.get('access-control-allow-origin'), null);
  } finally {
    await s.close();
  }
});

test('the deepseek engine: default url and model, thinking on or off', async () => {
  const calls = [];
  const fetchImpl = async (url, init) => {
    calls.push({ url, init, body: JSON.parse(init.body) });
    return new Response(JSON.stringify({ choices: [{ message: { content: ' الجواب ', reasoning_content: 'تفكير' } }] }));
  };
  assert.equal(modelClient({ provider: 'deepseek', apiKey: '' }), null);
  const ask = modelClient({ provider: 'deepseek', apiKey: 'k', fetchImpl });
  assert.equal(await ask('نظام', 'سؤال'), 'الجواب');
  assert.equal(calls[0].url, 'https://api.deepseek.com/chat/completions');
  assert.equal(calls[0].init.headers.authorization, 'Bearer k');
  assert.equal(calls[0].body.model, 'deepseek-flash');
  assert.deepEqual(calls[0].body.thinking, { type: 'enabled' });
  assert.equal(calls[0].body.max_tokens, 8000);
  assert.equal(calls[0].body.temperature, undefined);

  const quick = modelClient({ provider: 'deepseek', apiKey: 'k', thinking: 'disabled', model: 'deepseek-v4-pro', fetchImpl });
  await quick('نظام', 'سؤال');
  assert.deepEqual(calls[1].body.thinking, { type: 'disabled' });
  assert.equal(calls[1].body.model, 'deepseek-v4-pro');
  assert.equal(calls[1].body.temperature, 0.4);

  const own = modelClient({ provider: 'openai', apiKey: 'k', baseUrl: 'http://gpu.local/v1/', model: 'qwen3', fetchImpl });
  await own('نظام', 'سؤال');
  assert.equal(calls[2].url, 'http://gpu.local/v1/chat/completions');
  assert.equal(calls[2].body.thinking, undefined);

  const failing = modelClient({ provider: 'deepseek', apiKey: 'k', fetchImpl: async () => new Response('no', { status: 402 }) });
  await assert.rejects(failing('a', 'b'), /model 402/);
});

test('the mistral engine is the default preset: EU url, no thinking field', async () => {
  const calls = [];
  const fetchImpl = async (url, init) => {
    calls.push({ url, body: JSON.parse(init.body) });
    return new Response(JSON.stringify({ choices: [{ message: { content: 'جواب' } }] }));
  };
  const ask = modelClient({ provider: 'mistral', apiKey: 'k', fetchImpl });
  assert.equal(await ask('نظام', 'سؤال'), 'جواب');
  assert.equal(calls[0].url, 'https://api.mistral.ai/v1/chat/completions');
  assert.equal(calls[0].body.model, 'mistral-medium-latest');
  assert.equal(calls[0].body.thinking, undefined);
  assert.equal(calls[0].body.temperature, 0.4);
  assert.equal(calls[0].body.max_tokens, 1200);
});
