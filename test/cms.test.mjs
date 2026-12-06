import assert from 'node:assert/strict';
import { test } from 'node:test';
import { testServer, seed, contactId } from './cms_fixture.mjs';
import { head, mediaType } from '../server/cms.mjs';
import { defaultTheme, normalizeTheme, presets, publicContent, validateContent } from '../server/schema.mjs';

const png = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jMCgAAAAASUVORK5CYII=', 'base64');
const pdf = Buffer.from('%PDF-1.7\nDocument\n%%EOF');
const credentials = { email: 'admin@example.com', password: 'test password for fixture' };

async function suite(test) {
  const { server, origin, client } = await testServer();
  test.after(() => new Promise(resolve => server.close(resolve)));
  let cookies = '';
  async function request(path, { as = 'admin', method = 'GET', data, file, headers = {} } = {}) {
    const response = await fetch(`${origin}/${path}`, {
      method, redirect: 'manual',
      headers: { Origin: origin, Cookie: as === 'admin' ? cookies : as === 'ordinary' ? 'portfolio_access=ordinary' : '',
        ...(data ? { 'Content-Type': 'application/json' } : {}), ...headers },
      body: file ?? (data ? JSON.stringify(data) : undefined),
    });
    if (response.status === 200 && path === 'auth/login') {
      cookies = response.headers.getSetCookie().map(cookie => cookie.split(';')[0]).join('; ');
    }
    return response;
  }
  const login = () => request('auth/login', { method: 'POST', data: credentials });
  return { request, login, client };
}

test('existing content validates and only visible collections are exposed', () => {
  const draft = validateContent(structuredClone(seed));
  assert.equal(draft.projects.length, 5);
  assert.equal(draft.experience.length, 3);
  assert.equal(draft.skills.length, 25);
  assert.equal(publicContent(draft).skills.length, 13);
  draft.projects[0].demo = 'ftp://example.com';
  assert.throws(() => validateContent(draft), /Live demo/);
});

test('the six Flutter presets validate and legacy appearance settings are retained', () => {
  assert.equal(Object.keys(presets).length, 6);
  for (const [name, preset] of Object.entries(presets)) {
    const theme = { ...defaultTheme, ...preset };
    const draft = validateContent({ ...seed, theme, savedThemes: [{ name, theme }] });
    assert.deepEqual(draft.theme, theme);
    assert.equal(draft.savedThemes[0].name, name);
    assert.equal(publicContent(draft).savedThemes, undefined);
  }
  const old = { ...seed.theme, primary: '#007766' };
  for (const key of ['shadowIntensity', 'siteLayout', 'projectLayout', 'glowStart']) delete old[key];
  assert.equal(normalizeTheme(old).primary, '#007766');
  assert.equal(normalizeTheme(old).projectLayout, 'bento');
});

test('all protected Flutter routes use the no-index app shell and auth routes remain reachable', async t => {
  const { request, login } = await suite(t);
  assert.equal((await request('admin-page')).status, 303);
  const auth = await request('admin-auth-page', { as: 'public' });
  assert.equal(auth.status, 200);
  assert.match(await auth.text(), /flutter_bootstrap\.js/);
  await login();
  const admin = await request('admin-page');
  assert.equal(admin.headers.get('x-robots-tag'), 'noindex, nofollow');
  assert.match(admin.headers.get('content-security-policy'), /connect-src [^;]*blob:/);
  assert.match(await admin.text(), /<title>Portfolio Studio<\/title>/);
});

test('admin routes enforce session, allowlist, origin and secure cookie attributes', async t => {
  const { request, login, client } = await suite(t);
  assert.equal((await request('admin-page')).status, 303);
  assert.equal((await request('admin/content')).status, 401);
  assert.equal((await request('admin/content', { as: 'ordinary' })).status, 401);
  assert.equal((await request('preview')).status, 401);
  assert.equal((await request('preview-page')).status, 303);
  assert.equal((await request('auth/login', { method: 'POST', data: credentials, headers: { Origin: 'http://other.example' } })).status, 403);
  const response = await login();
  assert.equal(response.status, 200);
  assert.equal(response.headers.getSetCookie().length, 2);
  assert.match(response.headers.get('set-cookie'), /HttpOnly; SameSite=Strict/);
  assert.equal((await request('admin-page')).status, 200);
  assert.equal((await request('admin/content')).status, 200);
  assert.equal((await request('auth/refresh', { method: 'POST', data: {} })).status, 200);
  assert.equal((await request('auth/forgot', { method: 'POST', data: { email: credentials.email } })).status, 204);
  assert.ok(client.calls.some(path => path.startsWith('recover?redirect_to=')));
  const reset = await request('auth/reset', { method: 'POST',
    data: { token: 'fixture-recovery-token', password: 'replacement test password' } });
  assert.equal(reset.status, 204);
  assert.ok(client.calls.includes('logout?scope=global'));
  assert.equal((await request('auth/logout', { method: 'POST' })).status, 204);
});

test('draft CRUD, theme, section order, publish, conflict, discard and restore', async t => {
  const { request, login } = await suite(t);
  await login();
  const state = await (await request('admin/content')).json();
  const draft = state.draft;
  draft.projects.shift();
  draft.projects[0].title = 'Updated project';
  draft.projects[0].featured = true;
  draft.skills.push({ id: contactId, name: 'New skill', visible: true, category: '' });
  draft.theme.mode = 'light';
  draft.theme.radius = 14;
  draft.sections.find(row => row.id === 'about').visible = false;
  draft.sections.unshift(draft.sections.splice(draft.sections.findIndex(section => section.id === 'projects'), 1)[0]);
  const change = (action, revision, version) => request('admin/content', { method: 'POST',
    data: { action, revision, version, content: draft } });
  assert.equal((await change('save', 1)).status, 200);
  const preview = (await (await request('preview')).json()).content;
  assert.equal(preview.theme.radius, 14);
  assert.equal(preview.sections[0].id, 'projects');
  assert.equal(preview.about.bio, '');
  assert.equal(preview.projects[0].title, 'Updated project');
  assert.equal(preview.projects[0].featured, true);
  assert.ok(preview.skills.find(skill => skill.name === 'New skill'));
  const prior = await request('public', { as: 'public' });
  assert.equal((await prior.json()).content.projects[0].title, 'Veromatic');
  assert.equal((await change('publish', 1)).status, 409);
  assert.equal((await change('publish', 2)).status, 200);
  const next = await request('public', { as: 'public', headers: { 'If-None-Match': prior.headers.get('etag') } });
  assert.equal(next.status, 200);
  assert.equal((await next.json()).content.projects[0].title, 'Updated project');
  assert.equal((await request('public', { headers: { 'If-None-Match': next.headers.get('etag') } })).status, 304);
  draft.theme.radius = 22;
  assert.equal((await change('save', 3)).status, 200);
  assert.equal((await change('discard', 4)).status, 200);
  assert.equal((await (await request('preview')).json()).content.theme.radius, 14);
  assert.equal((await change('restore', 5, 1)).status, 200);
  assert.equal((await (await request('public')).json()).content.projects[0].title, 'Veromatic');
});

test('private uploads become public on publishing and retained versions protect attached media', async t => {
  const { request, login } = await suite(t);
  await login();
  const upload = (file, mime, name) => request('admin/media', { method: 'POST', file,
    headers: { 'Content-Type': mime, 'X-File-Name': encodeURIComponent(name) } });
  assert.equal((await upload(pdf, 'image/png', 'file.png')).status, 415);
  const picture = await (await upload(png, 'image/png', 'profile.png')).json();
  const resume = await (await upload(pdf, 'application/pdf', 'resume.pdf')).json();
  const unused = await (await upload(png, 'image/png', 'unused.png')).json();
  assert.equal(mediaType(png), 'image/png');
  assert.equal((await request(`media/${picture.id}`, { as: 'public' })).status, 404);
  assert.equal((await request(`media/${picture.id}`)).status, 200);
  assert.equal((await request(`admin/media/${unused.id}`, { method: 'DELETE' })).status, 204);
  const draft = structuredClone(seed);
  draft.profile.photo = `/media/${picture.id}`;
  draft.profile.resume = `/media/${resume.id}`;
  const publish = revision => request('admin/content', { method: 'POST', data: { action: 'publish', content: draft, revision } });
  assert.equal((await publish(1)).status, 200);
  const downloadable = await request(`media/${resume.id}`, { as: 'public' });
  assert.match(downloadable.headers.get('content-disposition'), /attachment/);
  assert.deepEqual(Buffer.from(await downloadable.arrayBuffer()), pdf);
  draft.sections.find(row => row.id === 'hero').visible = false;
  assert.equal((await publish(2)).status, 200);
  assert.equal((await request(`media/${picture.id}`, { as: 'public' })).status, 404);
  assert.equal((await request(`admin/media/${picture.id}`, { method: 'DELETE' })).status, 409);
});

test('enquiries are private and SEO metadata is generated from the published state', async t => {
  const { request, login } = await suite(t);
  assert.equal((await request('contact', { method: 'POST', data: { name: 'Visitor', email: 'user@example.com', message: 'Hello' } })).status, 204);
  assert.equal((await request('admin/enquiries', { as: 'public' })).status, 401);
  await login();
  assert.equal((await (await request('admin/enquiries')).json())[0].message, 'Hello');
  assert.equal((await request(`admin/enquiries/${contactId}`, { method: 'PATCH', data: { read: true } })).status, 204);
  assert.equal((await (await request('admin/enquiries')).json())[0].read, true);
  assert.equal((await request(`admin/enquiries/${contactId}`, { method: 'DELETE' })).status, 204);
  const draft = structuredClone(seed);
  draft.seo.title = 'Example <Portfolio>';
  draft.seo.index = false;
  assert.equal((await request('admin/content', { method: 'POST', data: { action: 'publish', revision: 1, content: draft } })).status, 200);
  const page = await request('page', { as: 'public' });
  assert.equal(page.headers.get('x-robots-tag'), 'noindex, nofollow');
  assert.match(await page.text(), /Example &lt;Portfolio&gt;/);
  assert.match(await (await request('robots.txt')).text(), /Disallow: \//);
  assert.doesNotMatch(await (await request('sitemap.xml')).text(), /<loc>/);
  assert.match(head(draft, 'https://example.com', false), /application\/ld\+json/);
});
