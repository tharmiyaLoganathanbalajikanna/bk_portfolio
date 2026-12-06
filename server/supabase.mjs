export class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

export function connect(environment = process.env, fetcher = fetch) {
  const { SUPABASE_URL: url, SUPABASE_PUBLISHABLE_KEY: publishable, SUPABASE_SERVICE_ROLE_KEY: secret } = environment;
  if (!url || !publishable || !secret) return null;
  async function request(path, { token, service = true, method = 'GET', body, headers = {}, binary = false } = {}) {
    const key = service ? secret : publishable;
    const response = await fetcher(new URL(path, url), {
      method, signal: AbortSignal.timeout(15000),
      headers: {
        apikey: key,
        ...(token || key.startsWith('eyJ') ? { Authorization: `Bearer ${token || key}` } : {}),
        ...(body && !Buffer.isBuffer(body) ? { 'Content-Type': 'application/json' } : {}),
        ...headers,
      },
      body: Buffer.isBuffer(body) || body === undefined ? body : JSON.stringify(body),
    });
    if (response.ok && binary) return Buffer.from(await response.arrayBuffer());
    const data = await response.json().catch(() => null);
    if (!response.ok) {
      const status = response.status;
      const safeMessage = /^PT[45]\d\d$/.test(data?.code) ? data.message : null;
      throw new HttpError(status, safeMessage ?? 'The portfolio service could not complete the request.');
    }
    return data;
  }
  return {
    auth: (path, options) => request(`/auth/v1/${path}`, { service: false, ...options }),
    db: (path, options) => request(`/rest/v1/${path}`, options),
    storage: (id, options) => {
      if (options?.method === 'DELETE') {
        return request('/storage/v1/object/portfolio-media', { method: 'DELETE', body: { prefixes: [id] } });
      }
      const route = options?.binary ? 'object/authenticated' : 'object';
      return request(`/storage/v1/${route}/portfolio-media/${id}`, options);
    },
  };
}
