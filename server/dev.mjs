import { createServer } from 'node:http';
import { createReadStream, existsSync } from 'node:fs';
import { stat } from 'node:fs/promises';
import { extname, resolve, sep } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { handler } from './cms.mjs';

const build = fileURLToPath(new URL('../build/web/', import.meta.url));
const envFile = fileURLToPath(new URL('../.env', import.meta.url));
if (existsSync(envFile)) process.loadEnvFile(envFile);
const types = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8', '.json': 'application/json; charset=utf-8',
  '.css': 'text/css; charset=utf-8', '.png': 'image/png', '.wasm': 'application/wasm',
  '.ttf': 'font/ttf', '.otf': 'font/otf', '.bin': 'application/octet-stream',
};
const admin = new Set(['/admin/login', '/admin/forgot', '/admin/reset']);

export function serve(port = Number(process.env.PORT || 3000), { handle = handler(), host } = {}) {
  return createServer(async (req, res) => {
    const path = new URL(req.url, 'http://localhost').pathname.replace(/\/$/, '') || '/';
    if (path === '/') return handle(req, res, 'page');
    if (path === '/admin/preview') return handle(req, res, 'preview-page');
    if (admin.has(path)) return handle(req, res, 'admin-auth-page');
    if (path === '/admin' || path.startsWith('/admin/')) return handle(req, res, 'admin-page');
    if (path.startsWith('/api/cms/')) return handle(req, res, path.slice(9));
    if (path.startsWith('/media/') || ['/robots.txt', '/sitemap.xml'].includes(path)) return handle(req, res, path.slice(1));
    const file = resolve(build, `.${path}`);
    if (!file.startsWith(`${resolve(build)}${sep}`)) {
      res.writeHead(404).end();
      return;
    }
    const details = await stat(file).catch(() => null);
    if (!details?.isFile()) {
      res.writeHead(404, { 'Content-Type': 'text/plain' }).end('File unavailable. Run flutter build web first.');
      return;
    }
    res.writeHead(200, {
      'Content-Type': types[extname(file)] ?? 'application/octet-stream',
      'Cache-Control': 'no-cache', 'X-Content-Type-Options': 'nosniff',
      'Referrer-Policy': 'no-referrer', 'X-Frame-Options': 'SAMEORIGIN',
    });
    if (req.method === 'HEAD') res.end();
    else createReadStream(file).pipe(res);
  }).listen(port, host, () => console.log(`Portfolio running at http://${host || 'localhost'}:${port}`));
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) serve();
