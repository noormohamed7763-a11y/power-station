# دليل النشر والتشغيل الإنتاجي — منظومة PowerStation

هذا الدليل يشرح خطوة بخطوة كيفية نشر منظومة **PowerStation** على خادم Linux VPS في بيئة الإنتاج، وتفعيل HTTPS التلقائي، وجدولة النسخ الاحتياطي اليومي المشفّر بـ `AES-256`، وتجهيز أول محطة كهرباء تجارية.

---

## 1. النظرة المعمارية لبيئة الإنتاج

تتكون بيئة الإنتاج من ثلاث حاويات معزولة داخل شبكة Docker داخلية واحدة (`internal`)، بحيث لا يتعرض SQL Server أو الـ API للإنترنت مباشرة:

1. **`caddy` (`caddy:2-alpine`):** بوابة الدخول الوحيدة على المنفذين `80` و `443`، تُصدر وتُجدّد شهادة **HTTPS/TLS** تلقائياً عبر Let's Encrypt، وتمرر طلبات `/api/*` إلى حاوية الـ API، كما تعرض **بوابة مدير المنصة (`SuperAdmin Web Portal`)** على المسار `/superadmin/`.
2. **`api` (`.NET 10 LTS` — Non-Root `appuser`):** واجهة برمجة التطبيقات تعمل داخلياً على المنفذ `8080` مع فحص تلقائي لقوة مفتاح JWT ورفض LocalDB في الإنتاج (`ProductionSecurityValidator`).
3. **`sqlserver` (`SQL Server 2022 Express`):** قاعدة البيانات الرئيسية مع مجلد تخزين دائم (`sqlserver_data`) وفحص جاهزية (`healthcheck`) قبل بدء الـ API.
4. **الأجهزة الطرفية:**
   - **تطبيق المحصلين ومديري المحطات (`mobile/power_station_app/`):** يعمل أوفلاين بالكامل (SQLite + طباعة حرارية بلوتوث `58mm/80mm`) ويتزامن تلقائياً عبر HTTPS.
   - **تطبيق بوابة الرسائل (`mobile/sms_gateway_app/`):** يُثبّت على هاتف أندرويد في مكتب المحطة بشريحة أو شريحتين (سبأفون / يمن موبايل / يو) لإرسال الإشعارات بفاصل عشوائي `15–25` ثانية.

---

## 2. تجهيز خادم Linux VPS وتشغيل النظام

### المتطلبات الدنيا للخادم
- خادم Ubuntu 22.04 / 24.04 LTS بذاكرة **4 GB RAM** (يُنصح بها لتشغيل SQL Server Express + .NET 10 + Caddy بسلاسة) وقرص SSD بسعة 40 GB+.
- نطاق (`Domain`) موجّه سجل `A` الخاص به إلى عنوان IP العام للخادم (مثال: `api.station-system.example.com`).
- تثبيت Docker و Docker Compose Plugin و `openssl` و `gzip` (و `rclone` اختيارياً للنسخ السحابي الخارجي).

### خطوات التشغيل
```bash
# 1. استنساخ المستودع في /opt/powerstation
git clone https://github.com/noormohamed7763-a11y/power-station.git /opt/powerstation
cd /opt/powerstation

# 2. إنشاء ملف البيئة الإنتاجي من القالب (لا ترفع deploy/.env إلى Git أبداً)
cp deploy/.env.example deploy/.env
chmod 600 deploy/.env
nano deploy/.env
```

> **مهم جداً عند تعديل `deploy/.env`:**
> - ضع `JWT_SIGNING_KEY` عشوائياً بطول 64 حرفاً (يمكن توليده عبر: `openssl rand -base64 48`).
> - ضع كلمة مرور قوية لـ `MSSQL_SA_PASSWORD` و `BACKUP_ENCRYPTION_PASSPHRASE` و `SUPERADMIN_PASSWORD`.
> - تأكد من مطابقة `DOMAIN_NAME` و `CORS_ALLOWED_ORIGINS` لنطاق الخادم.

```bash
# 3. بناء وتشغيل حزمة الإنتاج
docker compose -f deploy/docker-compose.prod.yml --env-file deploy/.env up -d --build

# 4. التحقق من جاهزية النظام وقاعدة البيانات
curl -i https://api.station-system.example.com/api/v1/health/live
curl -i https://api.station-system.example.com/api/v1/health/ready
```

عند ظهور `"status": "Ready"` و `"database": "Connected"` تكون المنظومة جاهزة للعمل.

---

## 3. أول دخول لمدير المنصة (`SuperAdmin`) وتجهيز محطة تجارية

1. افتح بوابة مدير المنصة في المتصفح:
   `https://api.station-system.example.com/superadmin/`
2. سجّل الدخول بحساب `SUPERADMIN_USERNAME` و `SUPERADMIN_PASSWORD` المضبوط في `deploy/.env`.
3. انتقل إلى تبويب **`+ تجهيز محطة جديدة`** وأدخل:
   - بيانات المحطة والتسعيرة الافتراضية ومعايير الفصل.
   - مدة الترخيص (شهري / سنوي / أو **ترخيص دائم 2099**).
   - بيانات مدير المحطة الأول (الاسم، الهاتف اليمني، كلمة المرور).
4. انسخ **بطاقة التسليم** التي تظهر مباشرة بعد الحفظ وسلّمها لصاحب المحطة.
5. **إعداد بوابة الرسائل واستيراد المشتركين (من تطبيق مدير المحطة):**
   - يسجّل مدير المحطة الدخول بتطبيق `PowerStation` -> تبويب **`المشتركون`** -> **`استيراد Excel`** لرفع كشف المشتركين دفعة واحدة (`.xlsx` أو `.csv`) مع معاينة الأخطاء قبل الاعتماد.
   - من تبويب **`الإدارة`** -> **`بوابة رسائل SMS`** يقوم بتوليد مفتاح `X-Gateway-Key` لمرة واحدة، ثم إدخاله في تطبيق **`بوابة رسائل المحطة (SMS Gateway)`** على هاتف المكتب مع اختيار **`توزيع تلقائي على الشريحتين`** (بفاصل أمان عشوائي `15–25` ثانية تلقائياً).

---

## 4. النسخ الاحتياطي اليومي المشفّر (AES-256) وخطة الاستعادة

### تفعيل الجدولة اليومية
```bash
# إعطاء صلاحية التنفيذ لسكربتات النسخ والاستعادة
chmod +x /opt/powerstation/deploy/backup/backup_db.sh /opt/powerstation/deploy/backup/restore_db.sh

# تجربة نسخة احتياطية فورية يدوياً للتأكد
/opt/powerstation/deploy/backup/backup_db.sh

# إضافة الجدولة اليومية (03:00 فجراً بتوقيت اليمن)
crontab -e
# الصق السطر الموجود في deploy/backup/crontab.example:
# 0 0 * * * /opt/powerstation/deploy/backup/backup_db.sh >> /var/log/powerstation-backup.log 2>&1
```

### تفعيل النسخ السحابي الخارجي (Off-Site via `rclone`)
1. ثبّت وأعد `rclone config` لربط Google Drive أو Backblaze B2 أو S3 باسم مثلاً `offsite`.
2. ضع في `deploy/.env`:
   ```env
   RCLONE_REMOTE=offsite:powerstation-backups
   ```
   سيتم تلقائياً رفع النسخ **المشفّرة مسبقاً بـ AES-256** مع ملف `.sha256` دون أن يرى المزوّد السحابي أي بيانات غير مشفّرة.

### اختبار الاستعادة عند الطوارئ (Disaster Recovery Runbook)
```bash
# 1. أوقف حاوية الـ API مؤقتاً أثناء الاستعادة
docker compose -f /opt/powerstation/deploy/docker-compose.prod.yml stop api

# 2. نفّذ سكربت الاستعادة (يتحقق من SHA-256 ثم يفك التشفير ويستعيد القاعدة)
/opt/powerstation/deploy/backup/restore_db.sh /var/backups/powerstation/daily/powerstation_YYYY-MM-DD_HHMMSS.sql.gz.enc

# 3. أعد تشغيل الـ API وتحقق من الجاهزية
docker compose -f /opt/powerstation/deploy/docker-compose.prod.yml start api
curl -i https://api.station-system.example.com/api/v1/health/ready
```

---

## 5. بناء إصدارات أندرويد الموقّعة (`Release APK / AAB`)

1. أنشئ مفتاح التوقيع (`keystore`) واحفظه في مكان آمن خارج المستودع:
   ```bash
   keytool -genkey -v -keystore powerstation-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias powerstation-release
   ```
2. انسخ `android/key.properties.example` إلى `android/key.properties` في كل تطبيق (`mobile/power_station_app/` و `mobile/sms_gateway_app/`) واملأ بيانات المفتاح.
3. ابنِ الإصدار النهائي:
   ```bash
   cd mobile/power_station_app
   flutter build apk --release

   cd ../sms_gateway_app
   flutter build apk --release
   ```

---

## 6. قائمة التحقق الميداني قبل الإطلاق التجاري (Pre-Launch Field Pilot Checklist)

- [ ] **اختبار وضع الطيران (Offline Airplane Mode):** تسجيل قراءات ميدانية + سداد جزئي وكلي بدون إنترنت -> إعادة الشبكة -> التأكد من المزامنة الصامتة وتطابق الرصيد وكشف الحساب.
- [ ] **اختبار السداد المتزامن (الشارع + المكتب):** تسجيل دفعتين متزامنتين لنفس المشترك والتأكد من قبول كلتيهما وتحول الفائض تلقائياً لرصيد دائن سالب.
- [ ] **اختبار الطابعة الحرارية (`58mm` / `80mm`):** طباعة سند عربي فعلي والتأكد من وضوح خط `Cairo` ووجود `المستلم: [اسم الموظف]` وشارة `[نسخة أصلية]` ثم إعادة الطباعة وظهور `[نسخة مكررة - رقم 2]`.
- [ ] **اختبار فترة السماح (7 أيام) والترخيص المنتهي:** إنهاء ترخيص محطة تجريبية والتأكد من توقف القراءات الجديدة مع **استمرار نجاح مزامنة سندات القبض المعلقة وتصفية العُهد**.
- [ ] **اختبار استعادة النسخة الاحتياطية:** تنفيذ `backup_db.sh` ثم `restore_db.sh` والتحقق من سلامة البيانات بالكامل.
