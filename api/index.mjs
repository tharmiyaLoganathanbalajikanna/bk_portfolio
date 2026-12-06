import { handler } from '../server/cms.mjs';

const handle = handler();
export default function portfolio(req, res) {
  const route = new URL(req.url, 'http://localhost').searchParams.get('route') ?? '';
  return handle(req, res, route);
}
