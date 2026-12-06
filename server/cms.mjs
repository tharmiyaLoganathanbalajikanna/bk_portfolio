import { createHmac, randomUUID } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import { HttpError, connect } from './supabase.mjs';
import { emailPattern, idPattern, mediaReferences, normalizeContent, publicContent, validateContent } from './schema.mjs';

const defaultContent = JSON.parse(await readFile(new URL('../assets/portfolio.json', import.meta.url), 'utf8'));
const settings = process.env;
const noCache = 'private, no-store';
const revalidate = 'public, no-cache, must-revalidate';
const maxFile = 4 * 1024 * 1024;
const maxContent = 1024 * 1024;
const isId = new RegExp(`^${idPattern}$`);
const mediaList = 'id,name,mime,size,created_at,deleting';
const versionList = 'id,created_at,reason,restored_from';
const csv = (value, limit) => Math.max(0, Math.min(limit, Number(value) || 0));
const fail = (status, message) => { throw new HttpError(status, message); };

function send(response, status, payload, type = 'application/json; charset=utf-8', cache = noCache) {
  response.writeHead(status, {
    'Content-Type': type, 'Cache-Control': cache, 'X-Content-Type-Options': 'nosniff',
    'Referrer-Policy': 'no-referrer', 'X-Frame-Options': 'SAMEORIGIN',
  });
  response.end(type.startsWith('application/json') && payload != null ? JSON.stringify(payload) : payload);
}

function redirect(response, path) {
  response.writeHead(303, { Location: path, 'Cache-Control': noCache, 'Referrer-Policy': 'no-referrer' });
  response.end();
}

function one(rows, message = 'The requested record was not found.') {
  if (!rows?.[0]) fail(404, message);
  return rows[0];
}

function requestOrigin(req, env) {
  if (env.VERCEL_URL && env.VERCEL_ENV !== 'production') return `https://${env.VERCEL_URL}`;
  return new URL(env.SITE_URL || `http://${req.headers.host || 'localhost:3000'}`).origin;
}

function ensureOrigin(req, origin) {
  if (req.headers.origin !== origin || req.headers['sec-fetch-site'] === 'cross-site') {
    fail(403, 'The request must come from this website.');
  }
}

function readCookie(req, key) {
  const cookies = req.headers.cookie?.split(/;\s*/) ?? [];
  return cookies.find(value => value.startsWith(`${key}=`))?.slice(key.length + 1) || '';
}

function cookieNames(origin) {
  const prefix = origin.startsWith('https:') ? '__Host-' : '';
  return [`${prefix}portfolio_access`, `${prefix}portfolio_refresh`];
}

function setSession(response, origin, token = {}) {
  const secure = origin.startsWith('https:') ? '; Secure' : '';
  const values = [token.access_token, token.refresh_token];
  const ages = [Math.min(Number(token.expires_in) || 3600, 3600), 60 * 60 * 24 * 14];
  response.setHeader('Set-Cookie', cookieNames(origin).map((name, index) =>
    `${name}=${values[index] || ''}; Path=/; HttpOnly; SameSite=Strict; Max-Age=${values[index] ? ages[index] : 0}${secure}`));
}

async function admin(client, token, required = true) {
  if (token) {
    try {
      const user = await client.auth('user', { token });
      if (isId.test(user?.id) && (await client.db(`portfolio_admins?select=user_id&user_id=eq.${user.id}`)).length) {
        return user;
      }
    } catch (error) {
      if (![400, 401, 403].includes(error.status)) throw error;
    }
  }
  if (required) fail(401, 'Sign in with an authorized admin account.');
  return null;
}

async function raw(req, limit) {
  if (Number(req.headers['content-length']) > limit) fail(413, 'The upload is too large.');
  const chunks = [];
  let length = 0;
  for await (const chunk of req) {
    length += chunk.length;
    if (length > limit) fail(413, 'The upload is too large.');
    chunks.push(chunk);
  }
  return Buffer.concat(chunks);
}

async function body(req, limit = maxContent) {
  if (req.headers['content-type']?.split(';')[0] !== 'application/json') fail(415, 'Send JSON data.');
  try {
    const parsed = JSON.parse(await raw(req, limit));
    if (!parsed || Array.isArray(parsed) || typeof parsed !== 'object') fail(400, 'An object is required.');
    return parsed;
  } catch (error) {
    if (error instanceof HttpError) throw error;
    fail(400, 'Invalid JSON.');
  }
}

function string(value, max) {
  if (typeof value !== 'string' || value.length > max) fail(400, 'Check the submitted fields.');
  return value.trim();
}

function email(value) {
  const result = string(value, 254);
  if (!emailPattern.test(result)) fail(400, 'Enter a valid email address.');
  return result;
}

export function mediaType(data) {
  const bytes = (start, end) => data.subarray(start, end).toString('hex');
  const ascii = (start, end) => data.subarray(start, end).toString('ascii');
  if (data.length < 12) return null;
  if (bytes(0, 8) === '89504e470d0a1a0a' && ascii(12, 16) === 'IHDR') return 'image/png';
  if (bytes(0, 3) === 'ffd8ff' && bytes(data.length - 2, data.length) === 'ffd9') return 'image/jpeg';
  if (ascii(0, 4) === 'RIFF' && ascii(8, 12) === 'WEBP') return 'image/webp';
  if (['GIF87a', 'GIF89a'].includes(ascii(0, 6))) return 'image/gif';
  if (bytes(0, 4) === '00000100' && data.readUInt16LE(4) > 0) return 'image/x-icon';
  if (ascii(0, 5) === '%PDF-' && data.subarray(-1024).includes(Buffer.from('%%EOF'))) return 'application/pdf';
  return null;
}

async function published(client) {
  if (!client) return { content: publicContent(defaultContent), version: null, connected: false };
  const state = one(await client.db('portfolio_state?select=version:portfolio_versions(id,content,created_at)&id=eq.true'));
  return { content: publicContent(state.version.content), version: { id: state.version.id, created_at: state.version.created_at }, connected: true };
}

const escape = value => String(value).replace(/[&<>"']/g, character =>
  ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[character]);
const meta = (attribute, key, value) => value ? `<meta ${attribute}="${key}" content="${escape(value)}">` : '';
const scriptJson = value => JSON.stringify(value).replace(/</g, '\\u003c');

export function head(content, origin, index) {
  const { seo, profile, socials } = content;
  const canonical = new URL('/', origin).href;
  const image = seo.ogImage ? new URL(seo.ogImage, origin).href : '';
  const data = { '@context': 'https://schema.org', '@type': 'Person', name: profile.name,
    url: canonical, jobTitle: profile.titles.join(' / '), description: seo.description,
    sameAs: socials.map(item => item.url), ...(profile.photo ? { image: new URL(profile.photo, origin).href } : {}) };
  return [
    `<title>${escape(seo.title)}</title>`, meta('name', 'description', seo.description),
    meta('name', 'robots', index ? 'index,follow' : 'noindex,nofollow'),
    `<link rel="canonical" href="${escape(canonical)}">`,
    `<link rel="icon" href="${escape(seo.favicon || '/favicon.png')}">`,
    meta('property', 'og:type', 'website'), meta('property', 'og:url', canonical),
    meta('property', 'og:title', seo.ogTitle || seo.title),
    meta('property', 'og:description', seo.ogDescription || seo.description), meta('property', 'og:image', image),
    meta('name', 'twitter:card', seo.card), meta('name', 'twitter:title', seo.ogTitle || seo.title),
    meta('name', 'twitter:description', seo.ogDescription || seo.description), meta('name', 'twitter:image', image),
    `<script type="application/ld+json">${scriptJson(data)}</script>`,
  ].filter(Boolean).join('\n');
}

function cacheTag(req, response, version, namespace = 'content') {
  if (!version) return false;
  const tag = `"${namespace}-${version.id}"`;
  response.setHeader('ETag', tag);
  if (req.headers['if-none-match'] !== tag) return false;
  send(response, 304, null, 'application/json; charset=utf-8', revalidate);
  return true;
}

async function authRoute({ req, res, route, access, refresh, origin, client }) {
  const { method } = req;
  if (route === 'session' && method === 'GET') {
    const user = await admin(client, access);
    return send(res, 200, { email: user.email });
  }
  if (method !== 'POST') fail(405, 'This method is unavailable.');
  if (route === 'logout') {
    try {
      if (access) await client.auth('logout?scope=local', { method, token: access });
    } finally {
      setSession(res, origin);
    }
    return send(res, 204);
  }
  const input = await body(req, 4096);
  if (route === 'forgot') {
    const address = email(input.email);
    try {
      await client.auth(`recover?redirect_to=${encodeURIComponent(`${origin}/admin/reset`)}`, { method, body: { email: address } });
    } catch (error) {
      if (error.status === 429) fail(429, 'Wait a moment before requesting another reset email.');
      if (![400, 404].includes(error.status)) throw error;
    }
    return send(res, 204);
  }
  let token;
  try {
    if (route === 'login') {
      const password = string(input.password, 256);
      if (!password) fail(400, 'Enter your password.');
      token = await client.auth('token?grant_type=password', { method, body: { email: email(input.email), password: input.password } });
    } else if (route === 'refresh') {
      if (!refresh) fail(401, 'Your session ended. Sign in again.');
      token = await client.auth('token?grant_type=refresh_token', { method, body: { refresh_token: refresh } });
    } else if (route === 'reset') {
      const hash = string(input.token, 256);
      const password = string(input.password, 256);
      if (!/^[\w-]{16,256}$/.test(hash) || password.length < 12) fail(400, 'Use a valid reset link and at least 12 password characters.');
      token = await client.auth('verify', { method, body: { type: 'recovery', token_hash: hash } });
      await admin(client, token.access_token);
      await client.auth('user', { method: 'PUT', token: token.access_token, body: { password: input.password } });
      await client.auth('logout?scope=global', { method, token: token.access_token });
      setSession(res, origin);
      return send(res, 204);
    } else {
      fail(404, 'The route was not found.');
    }
    const user = await admin(client, token.access_token);
    setSession(res, origin, token);
    return send(res, 200, { email: user.email });
  } catch (error) {
    if (![400, 401, 403].includes(error.status)) throw error;
    fail(401, route === 'reset' ? 'The reset link or password was rejected. Request a new link and try again.' :
      'Sign-in failed. Check your credentials and admin access.');
  }
}

async function adminRoute({ req, res, route, url, client, user }) {
  const { method } = req;
  if (route === 'content' && method === 'GET') {
    const state = one(await client.db('portfolio_state?select=revision,draft,draft_updated_at,published_id&id=eq.true'));
    return send(res, 200, { ...state, draft: normalizeContent(state.draft) });
  }
  if (route === 'content' && method === 'POST') {
    const input = await body(req);
    const { action, revision, version } = input;
    if (!Number.isSafeInteger(revision) || revision < 1 || !['save', 'publish', 'discard', 'restore'].includes(action)) fail(400, 'Invalid publishing request.');
    if (action === 'restore' && (!Number.isSafeInteger(version) || version < 1)) fail(400, 'Choose a published version.');
    let content = null;
    let refs = [];
    if (['save', 'publish'].includes(action)) {
      try {
        content = validateContent(input.content);
        refs = [...mediaReferences(content)].flatMap(([id, kinds]) => [...kinds].map(kind => ({ id, kind })));
      } catch (error) {
        fail(400, error.message);
      }
    }
    const state = await client.db('rpc/portfolio_change', { method, body: { expected_revision: revision,
      operation: action, actor: user.id, content, target_version: version ?? null, media_refs: refs } });
    return send(res, 200, { ...state, draft: normalizeContent(state.draft) });
  }
  if (method === 'GET' && ['media', 'versions', 'enquiries'].includes(route)) {
    const offset = csv(url.searchParams.get('offset'), 1000000);
    const select = { media: mediaList, versions: versionList, enquiries: 'id,name,email,message,created_at,read' }[route];
    return send(res, 200, await client.db(`portfolio_${route}?select=${select}&order=created_at.desc,id.desc&limit=50&offset=${Math.floor(offset)}`));
  }
  if (route === 'media' && method === 'POST') {
    const file = await raw(req, maxFile);
    const mime = mediaType(file);
    if (!mime || mime !== req.headers['content-type']) fail(415, 'Upload a valid PNG, JPEG, WebP, GIF, ICO or PDF.');
    let name;
    try {
      name = decodeURIComponent(req.headers['x-file-name'] || '');
    } catch {
      fail(400, 'The file name is invalid.');
    }
    name = name.replace(/[\u0000-\u001f\u007f/\\]/g, '').trim().slice(0, 160);
    if (!name) fail(400, 'Give this file a name.');
    const id = randomUUID();
    await client.storage(id, { method, body: file, headers: { 'Content-Type': mime, 'Cache-Control': '0' } });
    try {
      const created = one(await client.db('portfolio_media', { method, body: { id, name, mime, size: file.length },
        headers: { Prefer: 'return=representation' } }));
      return send(res, 201, created);
    } catch (error) {
      await client.storage(id, { method: 'DELETE' }).catch(() => {});
      throw error;
    }
  }
  const [resource, id, tail] = route.split('/');
  if (!tail && isId.test(id)) {
    if (resource === 'media' && method === 'DELETE') {
      await client.db('rpc/portfolio_remove_media', { method: 'POST', body: { media_id: id } });
      await client.storage(id, { method });
      await client.db(`portfolio_media?id=eq.${id}`, { method });
      return send(res, 204);
    }
    if (resource === 'enquiries' && ['PATCH', 'DELETE'].includes(method)) {
      const update = method === 'PATCH' ? await body(req, 512) : null;
      if (update && typeof update.read !== 'boolean') fail(400, 'Choose whether the enquiry has been read.');
      await client.db(`portfolio_enquiries?id=eq.${id}`, { method, body: update ? { read: update.read } : undefined });
      return send(res, 204);
    }
  }
  fail(404, 'The route was not found.');
}

export function handler({ env = settings, client = connect(env), indexFile = new URL('../build/web/index.html', import.meta.url) } = {}) {
  return async (req, res, requestedRoute) => {
    try {
      const url = new URL(req.url, 'http://localhost');
      const route = requestedRoute ?? url.pathname.slice(1);
      const origin = requestOrigin(req, env);
      const canonical = new URL(env.SITE_URL || origin).origin;
      const [access, refresh] = cookieNames(origin).map(key => readCookie(req, key));
      const method = req.method === 'HEAD' ? 'GET' : req.method;
      if (['admin-page', 'admin-auth-page'].includes(route) && method === 'GET') {
        if (route === 'admin-page') {
          const allowed = client && await admin(client, access, false);
          if (!allowed && !(client && refresh)) return redirect(res, '/admin/login');
          if (url.pathname.replace(/\/$/, '') === '/admin') return redirect(res, '/admin/dashboard');
        }
        res.setHeader('X-Robots-Tag', 'noindex, nofollow');
        res.setHeader('Content-Security-Policy', "default-src 'self'; script-src 'self' 'wasm-unsafe-eval' blob:; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; connect-src 'self' blob: https://fonts.gstatic.com; font-src 'self' data: https://fonts.gstatic.com; frame-ancestors 'self'; base-uri 'self'; form-action 'self'");
        const html = await readFile(indexFile, 'utf8');
        return send(res, 200, html.replace(/<!-- CMS_HEAD_START -->[\s\S]*?<!-- CMS_HEAD_END -->/,
          '<title>Portfolio Studio</title><meta name="robots" content="noindex,nofollow"><link rel="icon" href="/favicon.png">'), 'text/html; charset=utf-8');
      }
      if (!client && env.VERCEL) fail(503, 'Connect the Supabase project to use the CMS.');
      if (route === 'public' && method === 'GET') {
        const snapshot = await published(client);
        if (!cacheTag(req, res, snapshot.version)) return send(res, 200, snapshot, undefined, revalidate);
        return;
      }
      if (['page', 'preview-page', 'robots.txt', 'sitemap.xml'].includes(route) && method === 'GET') {
        const preview = route === 'preview-page';
        if (preview && (!client || !(await admin(client, access, false)))) return redirect(res, '/admin/login');
        const snapshot = preview ? { content: publicContent(one(await client.db('portfolio_state?select=draft&id=eq.true')).draft) } : await published(client);
        const allowIndex = Boolean(snapshot.content.seo.index && !preview && canonical.startsWith('https:') &&
          (!env.VERCEL_ENV || env.VERCEL_ENV === 'production'));
        if (!allowIndex) res.setHeader('X-Robots-Tag', 'noindex, nofollow');
        if (route === 'robots.txt') {
          const rules = allowIndex ? `Disallow: /admin/\nDisallow: /api/\nSitemap: ${canonical}/sitemap.xml\n` : 'Disallow: /\n';
          return send(res, 200, `User-agent: *\n${rules}`, 'text/plain; charset=utf-8', revalidate);
        }
        if (route === 'sitemap.xml') {
          const entry = allowIndex ? `<url><loc>${escape(canonical)}/</loc>${snapshot.version ? `<lastmod>${escape(snapshot.version.created_at)}</lastmod>` : ''}</url>` : '';
          return send(res, 200, `<?xml version="1.0" encoding="UTF-8"?><urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">${entry}</urlset>`, 'application/xml; charset=utf-8', revalidate);
        }
        const html = await readFile(indexFile, 'utf8');
        const metadata = head(snapshot.content, canonical, allowIndex);
        const bootstrap = `\n<script type="application/json" id="portfolio-snapshot">${scriptJson(snapshot)}</script>`;
        return send(res, 200, html.replace(/<!-- CMS_HEAD_START -->[\s\S]*?<!-- CMS_HEAD_END -->/, () =>
          metadata + bootstrap), 'text/html; charset=utf-8', preview ? noCache : revalidate);
      }
      if (!client) fail(503, 'Connect the Supabase project to use the CMS.');
      if (!['GET', 'HEAD'].includes(method)) ensureOrigin(req, origin);
      if (route.startsWith('auth/')) return await authRoute({ req, res, route: route.slice(5), access, refresh, origin, client });
      if (route.startsWith('admin/')) {
        const user = await admin(client, access);
        return await adminRoute({ req, res, route: route.slice(6), url, client, user });
      }
      if (route === 'preview' && method === 'GET') {
        await admin(client, access);
        const state = one(await client.db('portfolio_state?select=draft&id=eq.true'));
        return send(res, 200, { content: publicContent(state.draft) });
      }
      if (route === 'contact' && method === 'POST') {
        const input = await body(req, 20000);
        if (input.website) return send(res, 204);
        const { content } = await published(client);
        if (!content.contact.form) fail(403, 'The enquiry form is unavailable.');
        const name = string(input.name, 100);
        const message = string(input.message, 4000);
        if (!name || !message) fail(400, 'Enter your name and message.');
        const ip = (env.VERCEL ? req.headers['x-vercel-forwarded-for']?.split(',')[0] : req.socket?.remoteAddress) || 'unknown';
        const bucket = createHmac('sha256', env.SUPABASE_SERVICE_ROLE_KEY).update(ip).digest('hex');
        await client.db('rpc/portfolio_submit_enquiry', { method, body: { bucket_key: bucket, sender: name, address: email(input.email), body: message } });
        return send(res, 204);
      }
      const id = route.startsWith('media/') ? route.slice(6) : '';
      if (isId.test(id) && method === 'GET') {
        const { content, version } = await published(client);
        const visible = mediaReferences(content).has(id);
        if (!visible && !(await admin(client, access, false))) fail(404, 'The file was not found.');
        const file = one(await client.db(`portfolio_media?select=${mediaList}&id=eq.${id}&deleting=eq.false`));
        if (visible && cacheTag(req, res, version, id)) return;
        const data = await client.storage(id, { binary: true });
        res.setHeader('Content-Security-Policy', "default-src 'none'; sandbox");
        if (file.mime === 'application/pdf') {
          const name = encodeURIComponent(file.name).replace(/['()*]/g, c => `%${c.charCodeAt(0).toString(16)}`);
          res.setHeader('Content-Disposition', `attachment; filename*=UTF-8''${name}`);
        }
        return send(res, 200, data, file.mime, visible ? revalidate : noCache);
      }
      fail(404, 'The route was not found.');
    } catch (error) {
      if (!res.headersSent) {
        const status = error instanceof HttpError && error.status < 500 ? error.status : 503;
        if (status === 503 && !(error instanceof HttpError)) console.error('Portfolio service unavailable', error.message);
        send(res, status, { error: status === 503 ? (error.status === 503 ? error.message : 'The portfolio service is temporarily unavailable.') : error.message });
      }
    }
  };
}
