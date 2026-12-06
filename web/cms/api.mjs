export class ApiError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

let pendingRefresh;
export async function api(path, { method = 'GET', data, file, retry = true } = {}) {
  const headers = file ? {
    'Content-Type': file.type || (file.name.endsWith('.ico') ? 'image/x-icon' : 'application/octet-stream'),
    'X-File-Name': encodeURIComponent(file.name),
  } : data === undefined ? {} : { 'Content-Type': 'application/json' };
  if (headers['Content-Type'] === 'image/vnd.microsoft.icon') headers['Content-Type'] = 'image/x-icon';
  let response;
  try {
    response = await fetch(`/api/cms/${path}`, {
      method, headers, body: file || (data === undefined ? undefined : JSON.stringify(data)),
      credentials: 'same-origin', cache: 'no-store', signal: AbortSignal.timeout(25000),
    });
  } catch {
    throw new ApiError(0, 'The portfolio service is unreachable. Try again.');
  }
  const result = response.status === 204 ? null : await response.json().catch(() => null);
  if (response.status === 401 && retry && (path === 'auth/session' || path.startsWith('admin/'))) {
    pendingRefresh ??= api('auth/refresh', { method: 'POST', data: {}, retry: false }).finally(() => { pendingRefresh = null; });
    await pendingRefresh;
    return api(path, { method, data, file, retry: false });
  }
  if (!response.ok) throw new ApiError(response.status, result?.error || 'The portfolio service could not complete the request.');
  return result;
}
