// Creates the starting structure in Firestore. Safe to re-run: existing
// documents are left as they are (teachers' work is never overwritten).
//   ADMIN_EMAILS  comma-separated Google emails to add as admins
//   GOOGLE_APPLICATION_CREDENTIALS  the service account key file
import { initializeApp, applicationDefault } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';

initializeApp({ credential: applicationDefault(), projectId: 'nour-platform-e7522' });
const db = getFirestore();

const tracks = [
  { id: 'intensive', kind: 'intensive', title: 'المكثّفات', subtitle: 'مراجعة مركّزة قبل امتحانات ٢٠٢٧', order: 1 },
  { id: 'full', kind: 'fullCourse', title: 'المنهاج الكامل', subtitle: 'شرح كامل لكل الدروس', order: 2 },
  { id: 'foundation', kind: 'foundation', title: 'التأسيس', subtitle: 'قواعد من السنوات الماضية', order: 3 },
];

// Mathematics follows the demo outline until the math teacher corrects it.
const mathSections = [
  ['التحليل', ['النهايات والاستمرار', 'الاشتقاق وتطبيقاته', 'التكامل', 'التوابع اللوغاريتمية والأسية']],
  ['الجبر', ['الأعداد العقدية', 'المتتاليات', 'الاحتمالات']],
  ['الهندسة', ['الهندسة في الفضاء']],
];

const subjects = [
  ['math', 'الرياضيات', 'ر', mathSections],
  ['physics', 'الفيزياء', 'ف', []],
  ['chemistry', 'الكيمياء', 'ك', []],
  ['biology', 'علم الأحياء', 'ع', []],
  ['arabic', 'اللغة العربية', 'ض', []],
  ['english', 'اللغة الإنكليزية', 'E', []],
];

let created = 0;
async function createIfMissing(ref, data) {
  const snap = await ref.get();
  if (snap.exists) return;
  await ref.set({ ...data, createdAt: FieldValue.serverTimestamp() });
  created++;
  console.log('created', ref.path);
}

for (const t of tracks) {
  const { id, ...data } = t;
  await createIfMissing(db.collection('tracks').doc(id), data);
  const list = t.id === 'foundation' ? subjects.filter(([k]) => ['math', 'physics', 'arabic'].includes(k)) : subjects;
  for (let i = 0; i < list.length; i++) {
    const [key, title, glyph, sections] = list[i];
    const sid = `${t.id}-${key}`;
    await createIfMissing(db.collection('subjects').doc(sid), {
      trackId: t.id,
      title,
      glyph,
      teacherName: 'أستاذ المادة',
      order: i + 1,
      sections: sections.map(([stitle, units], s) => ({
        id: `${sid}-s${s}`,
        title: stitle,
        units: units.map((utitle, u) => ({ id: `${sid}-s${s}-u${u}`, title: utitle, lessons: [] })),
      })),
    });
  }
}

const rolesRef = db.collection('config').doc('roles');
const roles = (await rolesRef.get()).data() ?? {};
const admins = new Set((roles.admins ?? []).map((e) => e.toLowerCase()));
for (const e of (process.env.ADMIN_EMAILS ?? '').split(',')) {
  if (e.trim()) admins.add(e.trim().toLowerCase());
}
await rolesRef.set(
  { admins: [...admins], teachers: roles.teachers ?? {}, directors: roles.directors ?? [] },
  { merge: true },
);
console.log(`roles: ${admins.size} admin(s), ${Object.keys(roles.teachers ?? {}).length} teacher(s)`);
console.log(`done, ${created} new document(s)`);
