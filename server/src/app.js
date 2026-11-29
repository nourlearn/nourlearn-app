// The server's requests (guide v1.14 section 6). Everything it needs comes in
// [deps], so the tests run it with fakes.
import { randomBytes } from 'node:crypto';
import { AuthError } from './jwt.js';
import { HttpError, rateLimiter, readBody, readJson, sendJson } from './http.js';
import {
  STAFF_LIMIT,
  TIER_LIMITS,
  dayKey,
  examRunning,
  findLesson,
  roleOf,
  subjectKeyOf,
  tierFor,
  trackOf,
} from './access.js';
import { buildSystem, buildUser, pickNotes } from './tutor.js';

const MB = 1024 * 1024;

/** What a teacher may upload for the smart tutor, and how big. */
export const UPLOAD_KINDS = {
  image: { types: ['image/jpeg', 'image/png', 'image/webp', 'image/heic'], max: 15 * MB },
  pdf: { types: ['application/pdf'], max: 25 * MB },
  word: { types: ['application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'application/msword'], max: 25 * MB },
  exam: { types: ['application/pdf', 'image/jpeg', 'image/png', 'image/webp'], max: 25 * MB },
  style: { types: ['image/jpeg', 'image/png', 'image/webp', 'image/heic', 'application/pdf'], max: 15 * MB },
  voice: { types: ['audio/mpeg', 'audio/mp4', 'audio/x-m4a', 'audio/wav', 'audio/ogg', 'audio/webm'], max: 60 * MB },
};

const EXT = {
  'image/jpeg': 'jpg', 'image/png': 'png', 'image/webp': 'webp', 'image/heic': 'heic', 'application/pdf': 'pdf',
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document': 'docx', 'application/msword': 'doc',
  'audio/mpeg': 'mp3', 'audio/mp4': 'm4a', 'audio/x-m4a': 'm4a', 'audio/wav': 'wav', 'audio/ogg': 'ogg', 'audio/webm': 'webm',
};

const PLAY_HOURS = 6;

export function createApp(deps) {
  const now = deps.now ?? (() => new Date());
  const log = deps.log ?? (() => {});
  const perIp = rateLimiter({ max: 120, windowMs: 60_000 });
  const perUser = rateLimiter({ max: 60, windowMs: 60_000 });
  const origins = new Set(deps.allowedOrigins ?? []);
  let rolesCache = { doc: null, until: 0 };

  async function rolesDoc() {
    if (rolesCache.doc && Date.now() < rolesCache.until) return rolesCache.doc;
    const doc = (await deps.db.get('config/roles'))?.data ?? {};
    rolesCache = { doc, until: Date.now() + 60_000 };
    return doc;
  }

  async function who(req) {
    const header = String(req.headers.authorization ?? '');
    if (!header.startsWith('Bearer ')) throw new AuthError('sign in first');
    const claims = await deps.verify(header.slice(7).trim());
    if (!perUser(claims.uid)) throw new HttpError(429, 'slow_down');
    const { role, subjectKey } = roleOf(claims.email, await rolesDoc());
    return { uid: claims.uid, email: claims.email ?? '', role, subjectKey };
  }

  /** Admins: every subject. Teachers: their own. Others: none. */
  const isStaffFor = (user, key) => user.role === 'admin' || (user.role === 'teacher' && user.subjectKey === key);

  async function subjectOr404(subjectId) {
    if (typeof subjectId !== 'string' || !/^[a-z]+-[a-z0-9_]+$/.test(subjectId)) throw new HttpError(400, 'bad_subject');
    const doc = await deps.db.get(`subjects/${subjectId}`);
    if (!doc) throw new HttpError(404, 'no_subject');
    return doc.data;
  }

  async function studentTier(uid, subjectId) {
    const subs = (await deps.db.query('subscriptions', [['userId', '==', uid]])).map((d) => d.data);
    return tierFor(subs, subjectId, now());
  }

  // ─────────────── Routes ───────────────

  async function health() {
    return { ok: true, version: deps.version ?? 'dev', tutor: Boolean(deps.ask), videos: Boolean(deps.bunny?.hasStream), files: Boolean(deps.bunny?.hasStorage) };
  }

  async function tutorAsk(req) {
    const user = await who(req);
    const body = await readJson(req);
    const question = String(body.question ?? '').trim();
    if (question.length < 2 || question.length > 2000) throw new HttpError(400, 'bad_question');
    const subjectId = body.subjectId;
    const subject = await subjectOr404(subjectId);
    const key = subjectKeyOf(subjectId);

    let limit = STAFF_LIMIT;
    if (user.role === 'teacher' && user.subjectKey !== key) throw new HttpError(403, 'not_your_subject');
    if (user.role === 'student' || user.role === 'director') {
      const tier = await studentTier(user.uid, subjectId);
      if (!tier) throw new HttpError(402, 'no_subscription');
      limit = TIER_LIMITS[tier] ?? TIER_LIMITS.standard;
      const exams = (await deps.db.list('bigExams', 100)).map((d) => d.data);
      if (examRunning(exams, trackOf(subjectId), now())) throw new HttpError(423, 'exam_running');
    }
    if (!deps.ask) throw new HttpError(503, 'tutor_not_ready');

    const usagePath = `users/${user.uid}/usage/${dayKey(now())}`;
    const used = Number((await deps.db.get(usagePath))?.data?.tutor ?? 0);
    if (used >= limit) throw new HttpError(429, 'daily_limit', `limit ${limit}`);

    const style = (await deps.db.get(`brain/${key}`))?.data ?? {};
    const notes = (await deps.db.list(`brain/${key}/notes`, 300)).map((d) => d.data);
    const system = buildSystem({ subjectTitle: subject.title, teacherName: subject.teacherName, style });
    const userText = buildUser({ question, lessonTitle: body.lessonTitle ? String(body.lessonTitle).slice(0, 200) : null, notes: pickNotes(notes, question) });
    const answer = await deps.ask(system, userText);
    if (!answer) throw new HttpError(502, 'empty_answer');

    await deps.db.increment(usagePath, 'tutor', 1, { day: dayKey(now()) });
    return { answer, left: Math.max(0, limit - used - 1), limit };
  }

  async function fileUpload(req, url) {
    const user = await who(req);
    const key = String(url.searchParams.get('subject') ?? '');
    const kind = String(url.searchParams.get('kind') ?? '');
    if (!/^[a-z0-9_]+$/.test(key)) throw new HttpError(400, 'bad_subject');
    if (!isStaffFor(user, key)) throw new HttpError(403, 'not_your_subject');
    const rule = UPLOAD_KINDS[kind];
    if (!rule) throw new HttpError(400, 'bad_kind');
    const type = String(req.headers['content-type'] ?? '').split(';')[0].trim().toLowerCase();
    if (!rule.types.includes(type)) throw new HttpError(415, 'bad_type');
    if (!deps.bunny?.hasStorage) throw new HttpError(503, 'storage_not_ready');
    let name = 'file';
    try {
      name = decodeURIComponent(String(req.headers['x-file-name'] ?? 'file'));
    } catch {
      // keep the default
    }
    name = name.replace(/[\\/\u0000-\u001f]/g, '_').slice(0, 120) || 'file';
    const bytes = await readBody(req, rule.max);
    if (bytes.length === 0) throw new HttpError(400, 'empty_file');
    const path = `brain/${key}/${kind}/${now().getTime()}-${randomBytes(6).toString('hex')}.${EXT[type] ?? 'bin'}`;
    await deps.bunny.putFile(path, bytes, type);
    const doc = await deps.db.add(`brain/${key}/files`, {
      name, kind, path, size: bytes.length, contentType: type, byUid: user.uid, byEmail: user.email, at: now(), status: 'uploaded',
    });
    return { id: doc?.id ?? null, path };
  }

  async function videoCreate(req) {
    const user = await who(req);
    const body = await readJson(req);
    const subjectId = String(body.subjectId ?? '');
    await subjectOr404(subjectId);
    if (!isStaffFor(user, subjectKeyOf(subjectId))) throw new HttpError(403, 'not_your_subject');
    if (!deps.bunny?.hasStream) throw new HttpError(503, 'videos_not_ready');
    const title = String(body.title ?? '').trim().slice(0, 200) || 'درس';
    const videoId = await deps.bunny.createVideo(`${subjectId} · ${title}`);
    const expires = Math.floor(now().getTime() / 1000) + 6 * 3600;
    return deps.bunny.uploadTicket(videoId, expires);
  }

  async function videoPlay(req) {
    const user = await who(req);
    const body = await readJson(req);
    const subjectId = String(body.subjectId ?? '');
    const subject = await subjectOr404(subjectId);
    const lesson = findLesson(subject, String(body.lessonId ?? ''));
    if (!lesson) throw new HttpError(404, 'no_lesson');
    if (!lesson.videoId) throw new HttpError(404, 'no_video');
    const staff = isStaffFor(user, subjectKeyOf(subjectId)) || user.role === 'director';
    if (!staff && !lesson.isFree && !(await studentTier(user.uid, subjectId))) throw new HttpError(402, 'no_subscription');
    if (!deps.bunny?.hasStream) throw new HttpError(503, 'videos_not_ready');
    const expires = Math.floor(now().getTime() / 1000) + PLAY_HOURS * 3600;
    return { url: deps.bunny.playUrl(lesson.videoId, expires), expires };
  }

  const routes = {
    'GET /health': health,
    'POST /tutor/ask': tutorAsk,
    'POST /files/upload': fileUpload,
    'POST /videos/create': videoCreate,
    'POST /videos/play': videoPlay,
  };

  return async function handle(req, res) {
    const origin = req.headers.origin;
    const cors = origin && origins.has(origin)
      ? {
          'access-control-allow-origin': origin,
          'access-control-allow-headers': 'authorization, content-type, x-file-name',
          'access-control-allow-methods': 'GET, POST, OPTIONS',
          'access-control-max-age': '600',
          vary: 'origin',
        }
      : {};
    const url = new URL(req.url ?? '/', 'http://local');
    try {
      if (req.method === 'OPTIONS') {
        res.writeHead(origin && origins.has(origin) ? 204 : 403, cors);
        res.end();
        return;
      }
      const ip = String(req.headers['x-forwarded-for'] ?? req.socket?.remoteAddress ?? '').split(',')[0].trim();
      if (!perIp(ip)) throw new HttpError(429, 'slow_down');
      const route = routes[`${req.method} ${url.pathname}`];
      if (!route) throw new HttpError(404, 'not_found');
      sendJson(res, 200, await route(req, url), cors);
    } catch (e) {
      const status = e instanceof AuthError ? 401 : e instanceof HttpError ? e.status : 500;
      const code = e instanceof AuthError ? 'unauthorized' : e instanceof HttpError ? e.code : 'server_error';
      if (status >= 500) log(`${req.method} ${url.pathname}: ${e.stack ?? e}`);
      if (!res.headersSent) sendJson(res, status, { error: code }, cors);
      else res.end();
    }
  };
}
