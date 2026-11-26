import {
  apiRequest,
  computePresetDateIso,
  escapeHtml,
} from './api.js';

const LICENSE_META = {
  1: { label: 'نشط', badgeClass: 'badge-active' },
  2: { label: 'فترة سماح', badgeClass: 'badge-grace' },
  3: { label: 'منتهي', badgeClass: 'badge-expired' },
  4: { label: 'معلّق', badgeClass: 'badge-suspended' },
};

export function initStationsModule({ showBanner }) {
  let allStations = [];
  let activeFilter = 'all';
  let searchQuery = '';
  let targetStationForLicense = null;
  let targetStationForStatus = null;

  const tbody = document.getElementById('stations-tbody');
  const searchInput = document.getElementById('stations-search');
  const filterChips = document.querySelectorAll('.chip[data-filter]');

  const kpiTotal = document.getElementById('kpi-total-stations');
  const kpiActive = document.getElementById('kpi-active-stations');
  const kpiGrace = document.getElementById('kpi-grace-stations');
  const kpiBlocked = document.getElementById('kpi-blocked-stations');
  const kpiSubs = document.getElementById('kpi-total-subscribers');

  // Renew License Modal elements
  const licenseModal = document.getElementById('modal-license');
  const licenseStationLabel = document.getElementById('modal-license-station');
  const renewDateInput = document.getElementById('renew-date-input');
  const renewReactivateChk = document.getElementById('renew-reactivate-chk');
  const renewCancelBtn = document.getElementById('btn-renew-cancel');
  const renewConfirmBtn = document.getElementById('btn-renew-confirm');

  // Confirm Status Modal elements
  const statusModal = document.getElementById('modal-status');
  const statusMsg = document.getElementById('modal-status-message');
  const statusCancelBtn = document.getElementById('btn-status-cancel');
  const statusConfirmBtn = document.getElementById('btn-status-confirm');

  searchInput.addEventListener('input', () => {
    searchQuery = searchInput.value.trim().toLowerCase();
    renderTable();
  });

  filterChips.forEach((chip) => {
    chip.addEventListener('click', () => {
      filterChips.forEach((c) => c.classList.remove('active'));
      chip.classList.add('active');
      activeFilter = chip.dataset.filter || 'all';
      renderTable();
    });
  });

  document.querySelectorAll('[data-renew-preset]').forEach((btn) => {
    btn.addEventListener('click', () => {
      renewDateInput.value = computePresetDateIso(btn.dataset.renewPreset);
    });
  });

  renewCancelBtn.addEventListener('click', () => {
    targetStationForLicense = null;
    licenseModal.classList.add('hidden');
  });

  renewConfirmBtn.addEventListener('click', async () => {
    if (!targetStationForLicense || !renewDateInput.value) {
      return;
    }

    renewConfirmBtn.disabled = true;
    const isoUtc = `${renewDateInput.value}T23:59:59Z`;

    const result = await apiRequest(
      `/api/v1/super-admin/stations/${targetStationForLicense.stationId}/license`,
      {
        method: 'PUT',
        body: {
          newLicenseExpiresAtUtc: isoUtc,
          reactivate: renewReactivateChk.checked,
        },
      },
    );

    renewConfirmBtn.disabled = false;
    licenseModal.classList.add('hidden');

    if (!result.ok) {
      showBanner(result.message, true);
      return;
    }

    showBanner(`تم تجديد ترخيص "${targetStationForLicense.name}" بنجاح.`, false);
    targetStationForLicense = null;
    await loadStations();
  });

  statusCancelBtn.addEventListener('click', () => {
    targetStationForStatus = null;
    statusModal.classList.add('hidden');
  });

  statusConfirmBtn.addEventListener('click', async () => {
    if (!targetStationForStatus) return;

    const nextActive = !targetStationForStatus.isActive;
    statusConfirmBtn.disabled = true;

    const result = await apiRequest(
      `/api/v1/super-admin/stations/${targetStationForStatus.stationId}/status`,
      {
        method: 'PATCH',
        body: { isActive: nextActive },
      },
    );

    statusConfirmBtn.disabled = false;
    statusModal.classList.add('hidden');

    if (!result.ok) {
      showBanner(result.message, true);
      return;
    }

    const actionText = nextActive ? 'إعادة تفعيل' : 'تعليق';
    showBanner(`تم ${actionText} محطة "${targetStationForStatus.name}" بنجاح.`, false);
    targetStationForStatus = null;
    await loadStations();
  });

  function updateKpis() {
    let activeCount = 0;
    let graceCount = 0;
    let blockedCount = 0;
    let totalSubs = 0;

    for (const st of allStations) {
      if (st.licenseStatus === 1) activeCount++;
      else if (st.licenseStatus === 2) graceCount++;
      else blockedCount++;
      totalSubs += Number(st.activeSubscribersCount || 0);
    }

    kpiTotal.textContent = String(allStations.length);
    kpiActive.textContent = String(activeCount);
    kpiGrace.textContent = String(graceCount);
    kpiBlocked.textContent = String(blockedCount);
    kpiSubs.textContent = totalSubs.toLocaleString('en-US');
  }

  function renderTable() {
    const filtered = allStations.filter((st) => {
      if (activeFilter !== 'all' && String(st.licenseStatus) !== activeFilter) {
        return false;
      }
      if (searchQuery) {
        const hay = `${st.name} ${st.phone} ${st.address}`.toLowerCase();
        if (!hay.includes(searchQuery)) return false;
      }
      return true;
    });

    if (filtered.length === 0) {
      tbody.innerHTML = '<tr><td colspan="6" class="empty-cell">لا توجد محطات مطابقة للبحث أو التصفية.</td></tr>';
      return;
    }

    tbody.innerHTML = filtered
      .map((st) => {
        const meta = LICENSE_META[st.licenseStatus] || LICENSE_META[1];
        const expiryStr = st.isPerpetual
          ? '<strong>ترخيص دائم</strong>'
          : `<span class="numeric">${escapeHtml(String(st.licenseExpiresAtUtc || '').slice(0, 10))}</span>` +
            `<div class="station-meta-cell numeric">متبقي: ${Number(st.daysRemaining || 0)} يوم</div>`;

        const lastSyncStr = st.lastStationSyncUtc
          ? escapeHtml(new Date(st.lastStationSyncUtc).toLocaleString('ar-YE'))
          : 'لم تتزامن بعد';

        const toggleBtnClass = st.isActive ? 'btn-outline-danger' : 'btn-outline-success';
        const toggleBtnLabel = st.isActive ? 'تعليق' : 'إعادة تفعيل';

        return `
          <tr>
            <td>
              <div class="station-name-cell">${escapeHtml(st.name)}</div>
              <div class="station-meta-cell numeric">${escapeHtml(st.phone)} ${st.address ? '• ' + escapeHtml(st.address) : ''}</div>
            </td>
            <td><span class="badge ${meta.badgeClass}">${meta.label}</span></td>
            <td>${expiryStr}</td>
            <td class="numeric">
              <div>${Number(st.activeSubscribersCount || 0).toLocaleString('en-US')} مشترك</div>
              <div class="station-meta-cell">${Number(st.employeesCount || 0)} محصل</div>
            </td>
            <td class="station-meta-cell numeric">${lastSyncStr}</td>
            <td>
              <div class="action-cell">
                <button type="button" class="btn btn-outline btn-xs" data-action="renew" data-id="${st.stationId}">تجديد الترخيص</button>
                <button type="button" class="btn ${toggleBtnClass} btn-xs" data-action="toggle" data-id="${st.stationId}">${toggleBtnLabel}</button>
              </div>
            </td>
          </tr>
        `;
      })
      .join('');

    tbody.querySelectorAll('button[data-action]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const id = Number(btn.dataset.id);
        const station = allStations.find((s) => s.stationId === id);
        if (!station) return;

        if (btn.dataset.action === 'renew') {
          targetStationForLicense = station;
          licenseStationLabel.textContent = `المحطة: ${station.name} (هاتف: ${station.phone})`;
          renewDateInput.value = computePresetDateIso('365');
          renewReactivateChk.checked = true;
          licenseModal.classList.remove('hidden');
        } else if (btn.dataset.action === 'toggle') {
          targetStationForStatus = station;
          statusMsg.textContent = station.isActive
            ? `سيتم تعليق محطة "${station.name}" مؤقتاً (تتوقف القراءات والمشتركون الجدد بينما تبقى مزامنة سندات القبض المعلقة وتصفية العُهد متاحة).`
            : `سيتم إعادة تفعيل محطة "${station.name}" فوراً.`;
          statusConfirmBtn.className = station.isActive ? 'btn btn-danger' : 'btn btn-primary';
          statusConfirmBtn.textContent = station.isActive ? 'تأكيد التعليق' : 'تأكيد التفعيل';
          statusModal.classList.remove('hidden');
        }
      });
    });
  }

  async function loadStations() {
    tbody.innerHTML = '<tr><td colspan="6" class="empty-cell">جارٍ تحديث قائمة المحطات...</td></tr>';
    const result = await apiRequest('/api/v1/super-admin/stations');
    if (!result.ok) {
      showBanner(result.message, true);
      tbody.innerHTML = `<tr><td colspan="6" class="empty-cell">${escapeHtml(result.message)}</td></tr>`;
      return;
    }

    allStations = Array.isArray(result.data) ? result.data : [];
    updateKpis();
    renderTable();
  }

  return { loadStations };
}
