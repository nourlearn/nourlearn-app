// Bunny Stream (videos) and Bunny Storage (files), on Nour's own account
// (guide v1.14 sections 2 and 4). Keys stay on the server.
import { createHash } from 'node:crypto';

const sha256 = (s) => createHash('sha256').update(s).digest('hex');

/** Signature for a direct TUS upload from the teacher's device to Bunny. */
export function tusSignature({ libraryId, apiKey, expires, videoId }) {
  return sha256(`${libraryId}${apiKey}${expires}${videoId}`);
}

/** A playback link that stops working at [expires] (seconds). */
export function embedUrl({ libraryId, tokenKey, videoId, expires }) {
  const token = sha256(`${tokenKey}${videoId}${expires}`);
  return `https://iframe.mediadelivery.net/embed/${libraryId}/${videoId}?token=${token}&expires=${expires}`;
}

export function bunnyClient(cfg, { fetchImpl = fetch } = {}) {
  const stream = cfg.streamLibrary && cfg.streamKey && cfg.streamTokenKey;
  const storage = cfg.storageZone && cfg.storageKey;
  return {
    hasStream: Boolean(stream),
    hasStorage: Boolean(storage),

    async createVideo(title) {
      const res = await fetchImpl(`https://video.bunnycdn.com/library/${cfg.streamLibrary}/videos`, {
        method: 'POST',
        headers: { AccessKey: cfg.streamKey, 'content-type': 'application/json' },
        body: JSON.stringify({ title }),
      });
      if (!res.ok) throw new Error(`bunny video ${res.status}`);
      const body = await res.json();
      return body.guid;
    },

    uploadTicket(videoId, expires) {
      return {
        endpoint: 'https://video.bunnycdn.com/tusupload',
        libraryId: cfg.streamLibrary,
        videoId,
        expires,
        signature: tusSignature({ libraryId: cfg.streamLibrary, apiKey: cfg.streamKey, expires, videoId }),
      };
    },

    playUrl(videoId, expires) {
      return embedUrl({ libraryId: cfg.streamLibrary, tokenKey: cfg.streamTokenKey, videoId, expires });
    },

    async putFile(path, bytes, contentType) {
      const host = cfg.storageHost || 'storage.bunnycdn.com';
      const res = await fetchImpl(`https://${host}/${cfg.storageZone}/${path}`, {
        method: 'PUT',
        headers: { AccessKey: cfg.storageKey, 'content-type': contentType || 'application/octet-stream' },
        body: bytes,
      });
      if (!res.ok) throw new Error(`bunny storage ${res.status}`);
    },
  };
}
