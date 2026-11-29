// The smart tutor's prompt and the call to the model (guide v1.14 section 6).

/** Arabic text folded for matching: no diacritics, one form of alef/yaa/taa. */
export function normalize(text) {
  return String(text ?? '')
    .replace(/[ً-ٰٟـ]/g, '')
    .replace(/[أإآٱ]/g, 'ا')
    .replace(/ى/g, 'ي')
    .replace(/ة/g, 'ه')
    .replace(/ؤ/g, 'و')
    .replace(/ئ/g, 'ي')
    .toLowerCase();
}

const STOP = new Set(['في', 'من', 'على', 'الى', 'ان', 'عن', 'ما', 'هو', 'هي', 'كيف', 'لماذا', 'هل', 'مع', 'او', 'ثم', 'هذا', 'هذه', 'التي', 'الذي', 'كل', 'و', 'يا']);

/** A light Arabic stem: no و/ف/ب/ك/ل + ال in front, no plural or feminine ending. */
export function stem(w) {
  let s = w;
  for (const p of ['وال', 'فال', 'بال', 'كال', 'لل', 'ال']) {
    if (s.startsWith(p) && s.length - p.length >= 3) {
      s = s.slice(p.length);
      break;
    }
  }
  for (const e of ['ات', 'ون', 'ين', 'ها', 'ه', 'ي']) {
    if (s.endsWith(e) && s.length - e.length >= 3) {
      s = s.slice(0, -e.length);
      break;
    }
  }
  return s;
}

export function words(text) {
  return normalize(text)
    .split(/[^\p{L}\p{N}]+/u)
    .filter((w) => w.length > 1 && !STOP.has(w))
    .map(stem);
}

/** The teacher's notes closest to the question, within a size budget. */
export function pickNotes(notes, question, { max = 4, budget = 6000 } = {}) {
  const q = new Set(words(question));
  const scored = notes
    .map((n) => {
      const title = new Set(words(n.title));
      const body = words(n.body);
      let score = 0;
      for (const w of q) {
        if (title.has(w)) score += 3;
        score += Math.min(3, body.filter((b) => b === w).length);
      }
      return { n, score };
    })
    .filter((x) => x.score > 0)
    .sort((a, b) => b.score - a.score);
  const out = [];
  let used = 0;
  for (const { n } of scored) {
    const size = (n.title?.length ?? 0) + (n.body?.length ?? 0);
    if (out.length >= max || used + size > budget) continue;
    out.push(n);
    used += size;
  }
  return out;
}

/** System instructions: the teacher's own style first, then the house rules. */
export function buildSystem({ subjectTitle, teacherName, style }) {
  const lines = [
    `أنت «المدرس الذكي» لمادة ${subjectTitle || 'المادة'} على منصة نون لطلاب البكالوريا في سوريا، وتشرح بأسلوب ${teacherName || 'أستاذ المادة'} ومن شروحاته.`,
    'اكتب بالعربية الفصحى المبسّطة، إلا إذا طلب الأستاذ غير ذلك في تعليماته.',
    'اشرح خطوة بخطوة كما يشرح الأستاذ في الصف، وبجمل قصيرة. ابدأ بالفكرة ثم المثال.',
    'لا تعطِ الإجابة النهائية لتمرين مباشرة قبل أن تشرح الطريقة.',
    'إذا كان السؤال خارج المادة أو خارج منهاج البكالوريا السوري، فقل ذلك بلطف واقترح على الطالب تحويل السؤال إلى أستاذه.',
    'اكتب الرياضيات بهذه الكتابة فقط لأن التطبيق يعرضها: الأس x^(2)، الدليل u_(n)، الكسر (a)/(b)، الجذر √(x)، اللوغاريتم ln(x)، النهاية lim(x→a)، التكامل ∫_(a)^(b). لا تستخدم LaTeX.',
  ];
  if (style?.instructions?.trim()) {
    lines.push('', 'تعليمات الأستاذ (التزم بها أولاً):', style.instructions.trim());
  }
  const examples = (style?.examples ?? []).filter((e) => e?.q && e?.a).slice(0, 4);
  if (examples.length) {
    lines.push('', 'أمثلة لإجابات الأستاذ:');
    for (const e of examples) lines.push(`سؤال: ${e.q}`, `إجابة: ${e.a}`, '');
  }
  return lines.join('\n');
}

export function buildUser({ question, lessonTitle, notes }) {
  const parts = [];
  if (notes.length) {
    parts.push('من شروحات الأستاذ (استند إليها):');
    for (const n of notes) parts.push(`## ${n.title}\n${n.body}`);
    parts.push('');
  }
  if (lessonTitle) parts.push(`الطالب يدرس الآن درس: ${lessonTitle}`);
  parts.push(`سؤال الطالب: ${question}`);
  return parts.join('\n');
}

/**
 * The model behind the tutor. [provider]: "gemini" (Google AI Studio key) or
 * "openai" (any OpenAI-compatible API, e.g. one paid in crypto).
 */
export function modelClient({ provider, apiKey, model, baseUrl, fetchImpl = fetch, timeoutMs = 60_000 }) {
  if (!apiKey) return null;
  return async function ask(system, user) {
    const signal = AbortSignal.timeout(timeoutMs);
    if (provider === 'openai') {
      const res = await fetchImpl(`${(baseUrl || 'https://api.openai.com/v1').replace(/\/$/, '')}/chat/completions`, {
        method: 'POST',
        signal,
        headers: { authorization: `Bearer ${apiKey}`, 'content-type': 'application/json' },
        body: JSON.stringify({
          model,
          max_tokens: 1200,
          temperature: 0.4,
          messages: [
            { role: 'system', content: system },
            { role: 'user', content: user },
          ],
        }),
      });
      if (!res.ok) throw new Error(`model ${res.status}: ${(await res.text()).slice(0, 300)}`);
      const body = await res.json();
      return String(body.choices?.[0]?.message?.content ?? '').trim();
    }
    const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`;
    const res = await fetchImpl(url, {
      method: 'POST',
      signal,
      headers: { 'x-goog-api-key': apiKey, 'content-type': 'application/json' },
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: system }] },
        contents: [{ role: 'user', parts: [{ text: user }] }],
        generationConfig: { temperature: 0.4, maxOutputTokens: 1200 },
      }),
    });
    if (!res.ok) throw new Error(`model ${res.status}: ${(await res.text()).slice(0, 300)}`);
    const body = await res.json();
    return (body.candidates?.[0]?.content?.parts ?? []).map((p) => p.text ?? '').join('').trim();
  };
}
