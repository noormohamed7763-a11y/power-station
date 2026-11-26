# بوابة مدير المنصة — PowerStation SuperAdmin Web Portal

لوحة ويب مؤسسية خفيفة (`Zero-Dependency HTML5 / CSS3 / Modular ES6`) مخصصة لمدير المنصة (`SuperAdmin`) لإدارة المحطات التجارية، تجهيز محطات جديدة بضغطة زر، وتجديد أو تعليق التراخيص — معزولة تماماً عن تطبيق المحصلين والمدراء (`mobile/power_station_app/`).

---

## المزايا والوظائف المربوطة بالـ API

| الوظيفة | نقطة النهاية في الـ Backend |
| :--- | :--- |
| تسجيل دخول مدير المنصة | `POST /api/v1/super-admin/auth/login` |
| استعراض جميع المحطات ومؤشرات التراخيص والمزامنة | `GET /api/v1/super-admin/stations` |
| تجهيز محطة جديدة (معاملة `ACID` واحدة: المحطة + الخطة + المنطقة + الدورة + حساب المدير) + بطاقة تسليم قابلة للنسخ | `POST /api/v1/super-admin/stations` |
| تجديد الترخيص (شهري / ربعي / سنوي / دائم `2099`) | `PUT /api/v1/super-admin/stations/{id}/license` |
| تعليق أو إعادة تفعيل محطة | `PATCH /api/v1/super-admin/stations/{id}/status` |

---

## التشغيل المحلي السريع

1. شغّل الـ Backend أولاً من مجلد `backend/`:
   ```bash
   dotnet run --project src/PowerStation.API
   ```
2. شغّل خادماً ثابتاً خفيفاً لمجلد البوابة (لأن المتصفحات تتطلب HTTP لتحميل `ES Modules`):
   ```bash
   # باستخدام Python
   cd web/super_admin_portal
   python -m http.server 8085
   ```
   أو عبر `npx serve web/super_admin_portal -l 8085`.
3. افتح المتصفح على: `http://localhost:8085`
4. اضغط أيقونة الإعدادات (`⚙`) لضبط رابط الـ API (مثلاً `http://localhost:5120`)، ثم سجّل الدخول ببيانات بيئة التطوير:
   - **اسم المستخدم:** `superadmin`
   - **كلمة المرور:** `SuperAdmin@1234`

---

## الأمان والعزل
- تُحفظ جلسة الـ JWT في `sessionStorage` فقط وتُمسح تلقائياً عند إغلاق المتصفح أو استلام `401 Unauthorized`.
- رمز `SuperAdmin` لا يحتوي على `station_id` ولا يمكنه الوصول إلى نقاط المحطات (`/api/v1/admin/*`)، كما لا يمكن لمديري المحطات الوصول إلى `/api/v1/super-admin/*`.
- جميع خطوط `Cairo` مدمجة محلياً داخل `assets/fonts/cairo/` ولا تحتاج إلى أي CDN خارجي.
