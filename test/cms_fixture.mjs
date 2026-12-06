import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { handler } from '../server/cms.mjs';
import { HttpError } from '../server/supabase.mjs';
import { mediaReferences } from '../web/cms/schema.mjs';

export const seed = JSON.parse(await readFile(new URL('../assets/portfolio.json', import.meta.url), 'utf8'));
export const adminId = '00000000-0000-4000-8000-000000000001';
export const contactId = '00000000-0000-4000-8000-000000000002';
const clock = '2026-12-06T10:00:00Z';

export function fixture() {
  let state = { draft: structuredClone(seed), revision: 1, published_id: 1, draft_updated_at: clock };
  const versions = [{ id: 1, content: structuredClone(seed), created_at: clock, reason: 'migration' }];
  const media = new Map();
  const objects = new Map();
  const enquiries = [];
  const calls = [];
  const tokens = { access_token: 'access', refresh_token: 'refresh', expires_in: 3600 };
  return {
    calls, media, enquiries,
    async auth(path, { token, body } = {}) {
      calls.push(path);
      if (path === 'user') {
        if (token === 'access') return { id: adminId, email: 'admin@example.com' };
        if (token === 'ordinary') return { id: contactId, email: 'visitor@example.com' };
        throw new HttpError(401, 'Invalid session.');
      }
      if (path.startsWith('logout') || path.startsWith('recover?')) return null;
      if (path === 'token?grant_type=password' && body.email === 'admin@example.com' &&
          body.password === 'test password for fixture') return tokens;
      if (path === 'token?grant_type=refresh_token' && body.refresh_token === 'refresh') return tokens;
      if (path === 'verify' && body.token_hash === 'fixture-recovery-token') return tokens;
      throw new HttpError(401, 'Invalid credentials.');
    },
    async db(path, { method = 'GET', body } = {}) {
      const url = new URL(`http://db/${path}`);
      const id = url.searchParams.get('id')?.replace('eq.', '');
      switch (url.pathname) {
        case '/portfolio_admins':
          return url.searchParams.get('user_id') === `eq.${adminId}` ? [{ user_id: adminId }] : [];
        case '/portfolio_state':
          return [url.searchParams.get('select').startsWith('version:') ? { version: versions[state.published_id - 1] } : state];
        case '/portfolio_versions': return [...versions].reverse();
        case '/portfolio_media':
          if (method === 'POST') {
            media.set(body.id, { ...body, created_at: clock, deleting: false });
            return [media.get(body.id)];
          }
          if (method === 'DELETE') return media.delete(id);
          if (!id) return [...media.values()];
          return media.has(id) && !media.get(id).deleting ? [media.get(id)] : [];
        case '/portfolio_enquiries':
          if (method === 'GET') return enquiries;
          if (method === 'PATCH' && enquiries[0]?.id === id) enquiries[0].read = body.read;
          if (method === 'DELETE' && enquiries[0]?.id === id) enquiries.shift();
          return null;
        case '/rpc/portfolio_change': {
          const { expected_revision, operation, target_version, content, media_refs } = body;
          if (state.revision !== expected_revision) throw new HttpError(409, 'The revision changed.');
          for (const ref of media_refs) {
            const file = media.get(ref.id);
            if (!file || file.deleting || (ref.kind === 'image' && !file.mime.startsWith('image/')) ||
              (ref.kind === 'pdf' && file.mime !== 'application/pdf')) throw new HttpError(400, 'Invalid attachment.');
          }
          let draft = content;
          let published = state.published_id;
          if (operation === 'discard' || operation === 'restore') {
            draft = versions[(target_version ?? published) - 1]?.content;
            if (!draft) throw new HttpError(404, 'Version missing.');
          }
          if (operation === 'publish' || operation === 'restore') {
            published = versions.length + 1;
            versions.push({ id: published, content: draft, created_at: clock, reason: operation, restored_from: target_version });
          }
          state = { draft, revision: state.revision + 1, published_id: published, draft_updated_at: clock };
          return state;
        }
        case '/rpc/portfolio_remove_media': {
          const id = body.media_id;
          if ([state.draft, ...versions.map(version => version.content)].some(doc => mediaReferences(doc).has(id))) {
            throw new HttpError(409, 'The file is still referenced.');
          }
          media.get(id).deleting = true;
          return null;
        }
        case '/rpc/portfolio_submit_enquiry':
          enquiries.push({ id: contactId, name: body.sender, email: body.address, message: body.body, created_at: clock, read: false });
          return null;
        default: throw new Error(`Unhandled fixture resource: ${path}`);
      }
    },
    async storage(id, { method, body } = {}) {
      if (method === 'POST') objects.set(id, body);
      if (method === 'DELETE') objects.delete(id);
      return objects.get(id);
    },
  };
}

export async function testServer(client = fixture()) {
  const handle = handler({ env: { SUPABASE_SERVICE_ROLE_KEY: 'fixture-only' }, client,
    indexFile: new URL('../web/index.html', import.meta.url) });
  const server = createServer((req, res) => handle(req, res));
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  return { server, origin: `http://127.0.0.1:${server.address().port}`, client };
}
