// A small Firestore client over the REST API (guide v1.14). The server's
// service account works on the free plan, so no Cloud Functions are needed.
import { decodeFields, encodeFields, encodeValue } from './values.js';

export class Firestore {
  constructor({ projectId, accessToken, fetchImpl = fetch }) {
    this.projectId = projectId;
    this.accessToken = accessToken;
    this.fetchImpl = fetchImpl;
    this.root = `projects/${projectId}/databases/(default)/documents`;
    this.base = `https://firestore.googleapis.com/v1/${this.root}`;
  }

  async #call(url, init = {}) {
    const token = await this.accessToken();
    const res = await this.fetchImpl(url, {
      ...init,
      headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json', ...(init.headers ?? {}) },
    });
    if (res.status === 404 && (init.method ?? 'GET') === 'GET') return null;
    if (!res.ok) throw new Error(`firestore ${init.method ?? 'GET'} ${res.status}: ${await res.text()}`);
    return res.json();
  }

  static #doc(raw) {
    if (!raw?.name) return null;
    return { id: raw.name.split('/').pop(), path: raw.name, data: decodeFields(raw.fields) };
  }

  /** One document, or null. [path] like "config/roles". */
  async get(path) {
    return Firestore.#doc(await this.#call(`${this.base}/${path}`));
  }

  /** Documents of a collection (first [pageSize]). */
  async list(collectionPath, pageSize = 300) {
    const body = await this.#call(`${this.base}/${collectionPath}?pageSize=${pageSize}`);
    return (body?.documents ?? []).map(Firestore.#doc);
  }

  /**
   * Equality / comparison query on one collection.
   * [where]: [[field, op, value]] with op one of == < <= > >= array-contains.
   * [parent]: a document path for subcollections ("brain/math").
   */
  async query(collectionId, where = [], { limit = 100, parent = '' } = {}) {
    const ops = { '==': 'EQUAL', '<': 'LESS_THAN', '<=': 'LESS_THAN_OR_EQUAL', '>': 'GREATER_THAN', '>=': 'GREATER_THAN_OR_EQUAL', 'array-contains': 'ARRAY_CONTAINS' };
    const filters = where.map(([field, op, value]) => ({
      fieldFilter: { field: { fieldPath: field }, op: ops[op], value: encodeValue(value) },
    }));
    const structuredQuery = { from: [{ collectionId }], limit };
    if (filters.length === 1) structuredQuery.where = filters[0];
    if (filters.length > 1) structuredQuery.where = { compositeFilter: { op: 'AND', filters } };
    const url = parent ? `${this.base}/${parent}:runQuery` : `${this.base}:runQuery`;
    const rows = await this.#call(url, { method: 'POST', body: JSON.stringify({ structuredQuery }) });
    return (rows ?? []).filter((r) => r.document).map((r) => Firestore.#doc(r.document));
  }

  /** Writes the given fields; with [merge] the other fields stay. */
  async set(path, data, { merge = false } = {}) {
    const mask = merge ? Object.keys(data).map((f) => `updateMask.fieldPaths=${encodeURIComponent(f)}`).join('&') : '';
    const url = `${this.base}/${path}${mask ? `?${mask}` : ''}`;
    return Firestore.#doc(await this.#call(url, { method: 'PATCH', body: JSON.stringify({ fields: encodeFields(data) }) }));
  }

  /** A new document with a generated id. */
  async add(collectionPath, data) {
    return Firestore.#doc(
      await this.#call(`${this.base}/${collectionPath}`, { method: 'POST', body: JSON.stringify({ fields: encodeFields(data) }) }),
    );
  }

  /** Adds [by] to a number field (creating the document if needed). */
  async increment(path, field, by = 1, extra = {}) {
    const write = {
      update: { name: `${this.root}/${path}`, fields: encodeFields(extra) },
      updateMask: { fieldPaths: Object.keys(extra) },
      updateTransforms: [{ fieldPath: field, increment: { integerValue: String(by) } }],
    };
    return this.#call(`${this.base}:commit`, { method: 'POST', body: JSON.stringify({ writes: [write] }) });
  }
}
