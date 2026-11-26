import { getSession, onUnauthorized } from './api.js';
import { initAuthModule } from './auth.js';
import { initProvisionModule } from './provision.js';
import { initStationsModule } from './stations.js';

const loginView = document.getElementById('login-view');
const portalView = document.getElementById('portal-view');
const adminMeta = document.getElementById('topbar-admin-meta');
const portalBanner = document.getElementById('portal-banner');

const tabStations = document.getElementById('tab-stations');
const tabProvision = document.getElementById('tab-provision');
const navButtons = document.querySelectorAll('.nav-tab[data-tab]');
const refreshBtn = document.getElementById('btn-refresh-stations');
const logoutBtn = document.getElementById('btn-logout');

function showBanner(message, isError = false) {
  if (!message) {
    portalBanner.classList.add('hidden');
    portalBanner.textContent = '';
    return;
  }
  portalBanner.className = `alert ${isError ? 'alert-danger' : 'alert-success'}`;
  portalBanner.textContent = message;
  portalBanner.classList.remove('hidden');
}

function switchTab(tabName) {
  showBanner(null);
  navButtons.forEach((btn) => {
    btn.classList.toggle('active', btn.dataset.tab === tabName);
  });
  tabStations.classList.toggle('hidden', tabName !== 'stations');
  tabProvision.classList.toggle('hidden', tabName !== 'provision');
}

const stationsModule = initStationsModule({ showBanner });

const authModule = initAuthModule({
  onLoginSuccess: async (session) => {
    enterPortal(session);
    await stationsModule.loadStations();
  },
});

initProvisionModule({
  showBanner,
  onProvisioned: async () => {
    await stationsModule.loadStations();
  },
  onNavigateStations: () => switchTab('stations'),
});

function enterPortal(session) {
  adminMeta.textContent = `${session.fullName} (${session.username})`;
  loginView.classList.add('hidden');
  portalView.classList.remove('hidden');
  switchTab('stations');
}

function exitPortal(message = null) {
  portalView.classList.add('hidden');
  loginView.classList.remove('hidden');
  showBanner(null);
  if (message) {
    authModule.showLoginError(message);
  }
}

onUnauthorized((msg) => exitPortal(msg));

navButtons.forEach((btn) => {
  btn.addEventListener('click', () => switchTab(btn.dataset.tab));
});

refreshBtn.addEventListener('click', async () => {
  showBanner(null);
  await stationsModule.loadStations();
});

logoutBtn.addEventListener('click', () => {
  authModule.logout();
  exitPortal();
});

// Boot: restore active SuperAdmin session if present
const existingSession = getSession();
if (existingSession) {
  enterPortal(existingSession);
  stationsModule.loadStations();
}
