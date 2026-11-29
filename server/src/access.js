// Who may do what (guide v1.14 section 4). Mirrors the app and firestore.rules.

/** "intensive-math" → "math". */
export const subjectKeyOf = (subjectId) => String(subjectId).split('-').slice(1).join('-');
export const trackOf = (subjectId) => String(subjectId).split('-')[0];

/** config/roles → { role, subjectKey }. */
export function roleOf(email, rolesDoc) {
  const e = String(email ?? '').toLowerCase();
  if (!e) return { role: 'student' };
  const d = rolesDoc ?? {};
  const list = (k) => (Array.isArray(d[k]) ? d[k] : []).map((x) => String(x).toLowerCase());
  if (list('admins').includes(e)) return { role: 'admin' };
  for (const [k, v] of Object.entries(d.teachers ?? {})) {
    if (k.toLowerCase() === e) return { role: 'teacher', subjectKey: String(v) };
  }
  if (list('directors').includes(e)) return { role: 'director' };
  return { role: 'student' };
}

/** Same daily limits as PlanTier in lib/domain/billing.dart. */
export const TIER_LIMITS = { standard: 15, premium: 50 };
export const STAFF_LIMIT = 200;

export function isActive(sub, now) {
  if (!sub || sub.frozen) return false;
  const starts = sub.startsAt instanceof Date ? sub.startsAt : new Date(0);
  const ends = sub.endsAt instanceof Date ? sub.endsAt : new Date(0);
  return starts <= now && now < ends;
}

export function covers(sub, subjectId) {
  const ids = Array.isArray(sub.subjectIds) ? sub.subjectIds : [];
  if (ids.length === 0) return String(subjectId).startsWith(`${sub.trackId}-`);
  return ids.includes(subjectId);
}

/** The best tier among the subscriptions that open [subjectId] now, or null. */
export function tierFor(subs, subjectId, now) {
  let best = null;
  for (const s of subs) {
    if (!isActive(s, now) || !covers(s, subjectId)) continue;
    if (best === null || (TIER_LIMITS[s.tier] ?? 0) > (TIER_LIMITS[best] ?? 0)) best = s.tier ?? 'standard';
  }
  return best;
}

/** Is a scheduled big exam running now for this track? (tutor locked) */
export function examRunning(exams, trackId, now) {
  return exams.some((x) => {
    if (x.trackId !== trackId || !(x.startsAt instanceof Date)) return false;
    const end = new Date(x.startsAt.getTime() + (Number(x.minutes) || 60) * 60_000);
    return x.startsAt <= now && now < end;
  });
}

/** Finds a lesson in a subject document. */
export function findLesson(subjectDoc, lessonId) {
  for (const s of subjectDoc?.sections ?? []) {
    for (const u of s.units ?? []) {
      for (const l of u.lessons ?? []) {
        if (l.id === lessonId) return { ...l, unitId: u.id, unitTitle: u.title };
      }
    }
  }
  return null;
}

/** "2026-11-29" in Damascus time, for the daily question counter. */
export function dayKey(now) {
  return new Date(now.getTime() + 3 * 3600_000).toISOString().slice(0, 10);
}
