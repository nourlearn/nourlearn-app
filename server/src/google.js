// An access token for the server's own service account (noon-server, guide
// v1.14 section 4): Firestore read/write only.
import { signRs256 } from './jwt.js';

const TOKEN_URL = 'https://oauth2.googleapis.com/token';
const SCOPE = 'https://www.googleapis.com/auth/datastore';

export function serviceAccountTokens(sa, { fetchImpl = fetch, now = () => Date.now() } = {}) {
  if (!sa?.client_email || !sa?.private_key) throw new Error('service account key is incomplete');
  let cached = { token: null, until: 0 };
  return async function accessToken() {
    if (cached.token && now() < cached.until - 60_000) return cached.token;
    const iat = Math.floor(now() / 1000);
    const assertion = signRs256(
      { iss: sa.client_email, scope: SCOPE, aud: TOKEN_URL, iat, exp: iat + 3600 },
      sa.private_key,
      sa.private_key_id ? { kid: sa.private_key_id } : {},
    );
    const res = await fetchImpl(TOKEN_URL, {
      method: 'POST',
      headers: { 'content-type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({ grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion }),
    });
    if (!res.ok) throw new Error(`google token: ${res.status} ${await res.text()}`);
    const body = await res.json();
    cached = { token: body.access_token, until: now() + (body.expires_in ?? 3600) * 1000 };
    return cached.token;
  };
}
