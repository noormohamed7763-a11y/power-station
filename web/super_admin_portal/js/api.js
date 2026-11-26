/**
 * Unified HTTP client for PowerStation SuperAdmin API (/api/v1/super-admin/*).
 * Parses the backend Arabic Unified JSON Envelope ({ success, data, error, serverTimeUtc }).
 */

const SERVER_URL_KEY = 'ps_superadmin_server_url';
const SESSION_KEY = 'ps_superadmin_session';

export function getServerUrl() {
  const saved = localStorage.getItem(SERVER_URL_KEY);
  if (saved && saved.trim().length > 0) {
    return cleanBaseUrl(saved);
  }
  if (window.location.protocol === 'http:' || window.location.protocol === 'https:') {
    if (window.location.port === '5120' || window.location.port === '5000') {
      return window.location.origin;
    }
  }
  return 'http://localhost:5120';
}

export function setServerUrl(url) {
  const cleaned = cleanBaseUrl(url);
  if (cleaned) {
    localStorage.setItem(SERVER_URL_KEY, cleaned);
  }
  return getServerUrl();
}

export function getSession() {
  try {
    const raw = sessionStorage.getItem(SESSION_KEY);
    if (!raw) return null;
    const parsed = JSON.parse(raw);
    if (!parsed || !parsed.accessToken) return null;
    return parsed;
  } catch {
    return null;
  }
}

export function saveSession(session) {
  sessionStorage.setItem(SESSION_KEY, JSON.stringify(session));
}

export function clearSession() {
  sessionStorage.removeItem(SESSION_KEY);
}

let unauthorizedHandler = null;
export function onUnauthorized(callback) {
  unauthorizedHandler = callback;
}

function cleanBaseUrl(raw) {
  let trimmed = String(raw || '').trim();
  while (trimmed.endsWith('/')) {
    trimmed = trimmed.slice(0, -1);
  }
  return trimmed;
}

export async function apiRequest(path, { method = 'GET', body = null, requiresAuth = true } = {}) {
  const headers = {
    Accept: 'application/json',
  };

  if (body !== null) {
    headers['Content-Type'] = 'application/json';
  }

  if (requiresAuth) {
    const session = getSession();
    if (!session || !session.accessToken) {
      if (unauthorizedHandler) unauthorizedHandler('انتهت جلسة العمل، يرجى تسجيل الدخول مجدداً.');
      return { ok: false, code: 'UNAUTHORIZED', message: 'يرجى تسجيل الدخول أولاً.' };
    }
    headers.Authorization = `Bearer ${session.accessToken}`;
  }

  let response;
  try {
    response = await fetch(`${getServerUrl()}${path}`, {
      method,
      headers,
      body: body !== null ? JSON.stringify(body) : undefined,
    });
  } catch {
    return {
      ok: false,
      code: 'NETWORK_ERROR',
      message: 'تعذر الاتصال بخادم المنصة. تحقق من رابط الخادم والاتصال بالشبكة.',
    };
  }

  let envelope = null;
  try {
    envelope = await response.json();
  } catch {
    envelope = null;
  }

  if (response.status === 401 && requiresAuth) {
    clearSession();
    const msg = envelope?.error?.message || 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مجدداً.';
    if (unauthorizedHandler) unauthorizedHandler(msg);
    return { ok: false, code: 'UNAUTHORIZED', message: msg, statusCode: 401 };
  }

  if (envelope && envelope.success === true) {
    return {
      ok: true,
      data: envelope.data,
      serverTimeUtc: envelope.serverTimeUtc || null,
    };
  }

  const errCode = envelope?.error?.code || 'API_ERROR';
  const errMessage =
    envelope?.error?.message ||
    (response.status === 403
      ? 'ليس لديك صلاحية تنفيذ هذا الإجراء.'
      : 'تعذر تنفيذ الطلب من الخادم.');

  return {
    ok: false,
    code: errCode,
    message: errMessage,
    statusCode: response.status,
  };
}

export function normalizeDigits(raw) {
  return String(raw || '')
    .replace(/[٠-٩]/g, (d) => String(d.charCodeAt(0) - 0x0660))
    .replace(/[۰-۹]/g, (d) => String(d.charCodeAt(0) - 0x06F0))
    .trim();
}

export function escapeHtml(str) {
  return String(str ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

export function computePresetDateIso(preset) {
  if (preset === 'perpetual') {
    return '2099-12-31';
  }
  const days = Number(preset) || 30;
  const target = new Date(Date.now() + days * 24 * 60 * 60 * 1000);
  return target.toISOString().slice(0, 10);
}
