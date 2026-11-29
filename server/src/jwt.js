// JSON Web Tokens with only node:crypto (guide v1.14: no outside libraries).
import { createPublicKey, createSign, createVerify } from 'node:crypto';

export const b64url = (buf) => Buffer.from(buf).toString('base64url');
const fromB64url = (s) => Buffer.from(s, 'base64url');

export class AuthError extends Error {
  constructor(message) {
    super(message);
    this.status = 401;
  }
}

/** Splits a JWT without checking it. */
export function decodeJwt(token) {
  const parts = String(token ?? '').split('.');
  if (parts.length !== 3) throw new AuthError('malformed token');
  try {
    return {
      header: JSON.parse(fromB64url(parts[0]).toString('utf8')),
      payload: JSON.parse(fromB64url(parts[1]).toString('utf8')),
      signed: `${parts[0]}.${parts[1]}`,
      signature: fromB64url(parts[2]),
    };
  } catch {
    throw new AuthError('malformed token');
  }
}

/** Signs an RS256 JWT with a PEM private key (service accounts). */
export function signRs256(payload, privateKeyPem, header = {}) {
  const head = b64url(JSON.stringify({ alg: 'RS256', typ: 'JWT', ...header }));
  const body = b64url(JSON.stringify(payload));
  const signer = createSign('RSA-SHA256');
  signer.update(`${head}.${body}`);
  return `${head}.${body}.${b64url(signer.sign(privateKeyPem))}`;
}

const KEYS_URL = 'https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com';

/**
 * Google's public keys for Firebase ID tokens, cached as long as Google says.
 * [fetchImpl] is injectable for tests.
 */
export function googleKeySource({ fetchImpl = fetch, now = () => Date.now() } = {}) {
  let cache = { keys: new Map(), until: 0 };
  return async function keyFor(kid) {
    if (now() >= cache.until || !cache.keys.has(kid)) {
      const res = await fetchImpl(KEYS_URL);
      if (!res.ok) throw new Error(`google keys: ${res.status}`);
      const body = await res.json();
      const maxAge = /max-age=(\d+)/.exec(res.headers.get('cache-control') ?? '')?.[1];
      const keys = new Map();
      for (const jwk of body.keys ?? []) keys.set(jwk.kid, createPublicKey({ key: jwk, format: 'jwk' }));
      cache = { keys, until: now() + Math.max(60, Number(maxAge ?? 3600)) * 1000 };
    }
    return cache.keys.get(kid);
  };
}

/**
 * Checks a Firebase ID token as the Admin SDK does: RS256 with Google's key,
 * this project's audience and issuer, not expired, issued in the past, and a
 * user id. Returns the token's claims.
 */
export async function verifyFirebaseToken(token, { projectId, keyFor, now = () => Date.now() }) {
  const { header, payload, signed, signature } = decodeJwt(token);
  if (header.alg !== 'RS256' || !header.kid) throw new AuthError('bad token header');
  const key = await keyFor(header.kid);
  if (!key) throw new AuthError('unknown signing key');
  const verifier = createVerify('RSA-SHA256');
  verifier.update(signed);
  if (!verifier.verify(key, signature)) throw new AuthError('bad signature');
  const secs = Math.floor(now() / 1000);
  const skew = 300;
  if (payload.aud !== projectId) throw new AuthError('wrong project');
  if (payload.iss !== `https://securetoken.google.com/${projectId}`) throw new AuthError('wrong issuer');
  if (typeof payload.exp !== 'number' || payload.exp < secs - skew) throw new AuthError('token expired');
  if (typeof payload.iat !== 'number' || payload.iat > secs + skew) throw new AuthError('token from the future');
  if (typeof payload.sub !== 'string' || payload.sub.length === 0 || payload.sub.length > 128) {
    throw new AuthError('no user');
  }
  return { ...payload, uid: payload.sub };
}
