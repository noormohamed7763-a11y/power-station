import {
  apiRequest,
  computePresetDateIso,
  getServerUrl,
  normalizeDigits,
} from './api.js';

export function initProvisionModule({ showBanner, onProvisioned, onNavigateStations }) {
  const form = document.getElementById('provision-form');
  const submitBtn = document.getElementById('btn-provision-submit');
  const licenseDateInput = document.getElementById('prov-license-date');

  const resultCard = document.getElementById('provision-result-card');
  const handoverBox = document.getElementById('provision-handover-text');
  const copyBtn = document.getElementById('btn-copy-handover');
  const goStationsBtn = document.getElementById('btn-go-stations');
  const anotherBtn = document.getElementById('btn-provision-another');

  // Default license expiry: +1 year
  licenseDateInput.value = computePresetDateIso('365');

  document.querySelectorAll('[data-prov-preset]').forEach((btn) => {
    btn.addEventListener('click', () => {
      licenseDateInput.value = computePresetDateIso(btn.dataset.provPreset);
    });
  });

  copyBtn.addEventListener('click', async () => {
    try {
      await navigator.clipboard.writeText(handoverBox.textContent);
      showBanner('تم نسخ بطاقة تسليم بيانات المحطة إلى الحافظة.', false);
    } catch {
      showBanner('تعذر النسخ التلقائي — يمكنك تحديد النص ونسخه يدوياً.', true);
    }
  });

  goStationsBtn.addEventListener('click', () => {
    onNavigateStations();
  });

  anotherBtn.addEventListener('click', () => {
    resultCard.classList.add('hidden');
    form.classList.remove('hidden');
    form.reset();
    licenseDateInput.value = computePresetDateIso('365');
  });

  form.addEventListener('submit', async (event) => {
    event.preventDefault();

    const stationName = document.getElementById('prov-station-name').value.trim();
    const stationPhone = normalizeDigits(document.getElementById('prov-station-phone').value);
    const address = document.getElementById('prov-address').value.trim();
    const defaultKwhPrice = Number(normalizeDigits(document.getElementById('prov-kwh-price').value));
    const weeklyFixedFee = Number(normalizeDigits(document.getElementById('prov-fixed-fee').value));
    const minimumCharge = Number(normalizeDigits(document.getElementById('prov-min-charge').value));
    const disconnectionThreshold = Number(normalizeDigits(document.getElementById('prov-disc-debt').value));
    const maxOverdueWeeks = Number(normalizeDigits(document.getElementById('prov-disc-weeks').value));
    const initialZoneName = document.getElementById('prov-zone-name').value.trim();
    const initialCycleName = document.getElementById('prov-cycle-name').value.trim();

    const adminFullName = document.getElementById('prov-admin-name').value.trim();
    const adminPhone = normalizeDigits(document.getElementById('prov-admin-phone').value);
    const adminPassword = document.getElementById('prov-admin-password').value;
    const licenseDate = licenseDateInput.value;

    if (!stationName || !stationPhone || !adminFullName || !adminPhone || !adminPassword || !licenseDate) {
      showBanner('يرجى تعبئة جميع الحقول الإلزامية قبل التجهيز.', true);
      return;
    }

    submitBtn.disabled = true;
    submitBtn.textContent = 'جارٍ تجهيز المحطة...';

    const result = await apiRequest('/api/v1/super-admin/stations', {
      method: 'POST',
      body: {
        stationName,
        stationPhone,
        address,
        defaultKwhPrice,
        weeklyFixedFee,
        minimumCharge,
        disconnectionThreshold,
        maxOverdueWeeks,
        licenseExpiresAtUtc: `${licenseDate}T23:59:59Z`,
        adminFullName,
        adminPhone,
        adminPassword,
        initialZoneName: initialZoneName || null,
        initialCycleName: initialCycleName || null,
      },
    });

    submitBtn.disabled = false;
    submitBtn.textContent = 'تجهيز المحطة وإنشاء الحسابات';

    if (!result.ok) {
      showBanner(result.message, true);
      return;
    }

    const d = result.data;
    const licenseLine = d.isPerpetual
      ? 'ترخيص دائم (مدى الحياة)'
      : `صالح حتى: ${String(d.licenseExpiresAtUtc || '').slice(0, 10)}`;

    handoverBox.textContent = [
      `بطاقة تسليم محطة جديدة — PowerStation`,
      `========================================`,
      `اسم المحطة: ${d.stationName} (المعرّف: #${d.stationId})`,
      `حالة الترخيص: ${licenseLine}`,
      `رابط الخادم (API): ${getServerUrl()}`,
      `----------------------------------------`,
      `بيانات دخول مدير المحطة:`,
      `• الاسم: ${adminFullName}`,
      `• رقم الهاتف: ${d.adminPhone}`,
      `• كلمة المرور المؤقتة: ${adminPassword}`,
      `----------------------------------------`,
      `تم تلقائياً إنشاء: الخطة الافتراضية (#${d.defaultPlanId}) • المنطقة الأولى (#${d.initialZoneId}) • الدورة المفتوحة (#${d.initialBillingCycleId})`,
    ].join('\n');

    form.classList.add('hidden');
    resultCard.classList.remove('hidden');
    showBanner(`تم تجهيز "${d.stationName}" بنجاح وأصبحت جاهزة لتسجيل الدخول فوراً.`, false);
    await onProvisioned();
  });
}
