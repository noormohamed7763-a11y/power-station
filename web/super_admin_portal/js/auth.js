import {
  apiRequest,
  clearSession,
  getServerUrl,
  saveSession,
  setServerUrl,
} from './api.js';

export function initAuthModule({ onLoginSuccess }) {
  const form = document.getElementById('login-form');
  const usernameInput = document.getElementById('login-username');
  const passwordInput = document.getElementById('login-password');
  const submitBtn = document.getElementById('btn-login-submit');
  const errorBox = document.getElementById('login-error');
  const serverLabel = document.getElementById('login-server-label');
  const togglePwdBtn = document.getElementById('btn-toggle-password');

  const serverModal = document.getElementById('modal-server');
  const serverUrlInput = document.getElementById('server-url-input');
  const openServerBtn = document.getElementById('btn-login-server-cfg');
  const cancelServerBtn = document.getElementById('btn-server-cancel');
  const saveServerBtn = document.getElementById('btn-server-save');

  function refreshServerLabel() {
    serverLabel.textContent = getServerUrl();
  }

  function showLoginError(message) {
    if (!message) {
      errorBox.classList.add('hidden');
      errorBox.textContent = '';
      return;
    }
    errorBox.textContent = message;
    errorBox.classList.remove('hidden');
  }

  refreshServerLabel();

  togglePwdBtn.addEventListener('click', () => {
    const isPassword = passwordInput.type === 'password';
    passwordInput.type = isPassword ? 'text' : 'password';
    togglePwdBtn.textContent = isPassword ? 'إخفاء' : 'إظهار';
  });

  openServerBtn.addEventListener('click', () => {
    serverUrlInput.value = getServerUrl();
    serverModal.classList.remove('hidden');
  });

  cancelServerBtn.addEventListener('click', () => {
    serverModal.classList.add('hidden');
  });

  saveServerBtn.addEventListener('click', () => {
    const updated = serverUrlInput.value.trim();
    if (updated) {
      setServerUrl(updated);
      refreshServerLabel();
    }
    serverModal.classList.add('hidden');
  });

  form.addEventListener('submit', async (event) => {
    event.preventDefault();
    showLoginError(null);

    const username = usernameInput.value.trim();
    const password = passwordInput.value;

    if (!username || !password) {
      showLoginError('يرجى إدخال اسم المستخدم وكلمة المرور.');
      return;
    }

    submitBtn.disabled = true;
    submitBtn.textContent = 'جارٍ التحقق...';

    const result = await apiRequest('/api/v1/super-admin/auth/login', {
      method: 'POST',
      requiresAuth: false,
      body: { username, password },
    });

    submitBtn.disabled = false;
    submitBtn.textContent = 'تسجيل الدخول';

    if (!result.ok) {
      showLoginError(result.message);
      return;
    }

    saveSession(result.data);
    passwordInput.value = '';
    onLoginSuccess(result.data);
  });

  return {
    showLoginError,
    logout: () => {
      clearSession();
      refreshServerLabel();
    },
  };
}
