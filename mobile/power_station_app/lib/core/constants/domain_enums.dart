enum UserRole {
  admin(1),
  employee(2);

  const UserRole(this.code);
  final int code;

  static UserRole fromCode(int code) => switch (code) {
        1 => UserRole.admin,
        2 => UserRole.employee,
        _ => UserRole.employee,
      };
}

enum SubscriptionPlanType {
  standardUnifiedKwh(1),
  fixedFlatRate(2),
  customKwhRate(3),
  exemptOrSubsidized(4);

  const SubscriptionPlanType(this.code);
  final int code;

  static SubscriptionPlanType fromCode(int code) => switch (code) {
        1 => SubscriptionPlanType.standardUnifiedKwh,
        2 => SubscriptionPlanType.fixedFlatRate,
        3 => SubscriptionPlanType.customKwhRate,
        4 => SubscriptionPlanType.exemptOrSubsidized,
        _ => throw ArgumentError.value(code, 'code', 'نوع خطة الاشتراك غير صالح.'),
      };
}

enum ServiceStatus {
  active(1),
  disconnected(2),
  suspended(3);

  const ServiceStatus(this.code);
  final int code;

  static ServiceStatus fromCode(int code) => switch (code) {
        1 => ServiceStatus.active,
        2 => ServiceStatus.disconnected,
        3 => ServiceStatus.suspended,
        _ => ServiceStatus.active,
      };
}

enum ReadingStatus {
  normal(1),
  closedHouse(2),
  faultyMeter(3);

  const ReadingStatus(this.code);
  final int code;

  static ReadingStatus fromCode(int code) => switch (code) {
        1 => ReadingStatus.normal,
        2 => ReadingStatus.closedHouse,
        3 => ReadingStatus.faultyMeter,
        _ => throw ArgumentError.value(code, 'code', 'حالة القراءة غير صالحة.'),
      };
}

enum PaymentStatus {
  active(1),
  pendingCancellation(2),
  cancelled(3);

  const PaymentStatus(this.code);
  final int code;

  static PaymentStatus fromCode(int code) => switch (code) {
        1 => PaymentStatus.active,
        2 => PaymentStatus.pendingCancellation,
        3 => PaymentStatus.cancelled,
        _ => PaymentStatus.active,
      };
}

enum SyncStatus {
  pending(0),
  synced(1),
  failed(2);

  const SyncStatus(this.code);
  final int code;

  static SyncStatus fromCode(int code) => switch (code) {
        0 => SyncStatus.pending,
        1 => SyncStatus.synced,
        2 => SyncStatus.failed,
        _ => SyncStatus.pending,
      };
}

enum MeterReplacementType {
  burntOrFaulty(1, 'تبديل عداد تالف / محروق'),
  rollover9999To0000(2, 'تصفير / دوران العداد (9999 -> 0000)');

  const MeterReplacementType(this.code, this.arabicLabel);
  final int code;
  final String arabicLabel;

  static MeterReplacementType fromCode(int code) => switch (code) {
        1 => MeterReplacementType.burntOrFaulty,
        2 => MeterReplacementType.rollover9999To0000,
        _ => MeterReplacementType.burntOrFaulty,
      };
}

enum ReadingAnomalyType {
  none(0, 'طبيعي'),
  sharpSpike(1, 'ارتفاع حاد'),
  suspiciousDrop(2, 'انخفاض مشبوه'),
  duplicateCycleReading(3, 'قراءة مكررة بالدورة');

  const ReadingAnomalyType(this.code, this.arabicLabel);
  final int code;
  final String arabicLabel;

  static ReadingAnomalyType fromCode(int code) => switch (code) {
        0 => ReadingAnomalyType.none,
        1 => ReadingAnomalyType.sharpSpike,
        2 => ReadingAnomalyType.suspiciousDrop,
        3 => ReadingAnomalyType.duplicateCycleReading,
        _ => ReadingAnomalyType.none,
      };
}

enum SmsMessageType {
  weeklyInvoice(1, 'فاتورة أسبوعية'),
  paymentReceipt(2, 'سند قبض'),
  disconnectionWarning(3, 'إنذار فصل'),
  phoneChangeAlert(4, 'تنبيه تغيير هاتف');

  const SmsMessageType(this.code, this.arabicLabel);
  final int code;
  final String arabicLabel;

  static SmsMessageType fromCode(int code) => switch (code) {
        1 => SmsMessageType.weeklyInvoice,
        2 => SmsMessageType.paymentReceipt,
        3 => SmsMessageType.disconnectionWarning,
        4 => SmsMessageType.phoneChangeAlert,
        _ => SmsMessageType.weeklyInvoice,
      };
}

enum SmsPriority {
  critical(1, 'حرج'),
  high(2, 'مرتفع'),
  normal(3, 'عادي');

  const SmsPriority(this.code, this.arabicLabel);
  final int code;
  final String arabicLabel;

  static SmsPriority fromCode(int code) => switch (code) {
        1 => SmsPriority.critical,
        2 => SmsPriority.high,
        3 => SmsPriority.normal,
        _ => SmsPriority.normal,
      };
}

enum SmsStatus {
  pending(0, 'بانتظار الإرسال'),
  claimed(1, 'قيد المعالجة'),
  sent(2, 'مرسلة'),
  failed(3, 'فاشلة');

  const SmsStatus(this.code, this.arabicLabel);
  final int code;
  final String arabicLabel;

  static SmsStatus fromCode(int code) => switch (code) {
        0 => SmsStatus.pending,
        1 => SmsStatus.claimed,
        2 => SmsStatus.sent,
        3 => SmsStatus.failed,
        _ => SmsStatus.pending,
      };
}

enum LicenseStatus {
  active(1, 'نشط'),
  gracePeriod(2, 'فترة سماح'),
  expired(3, 'منتهي'),
  suspended(4, 'معلق');

  const LicenseStatus(this.code, this.arabicLabel);
  final int code;
  final String arabicLabel;

  static LicenseStatus fromCode(int code) => switch (code) {
        1 => LicenseStatus.active,
        2 => LicenseStatus.gracePeriod,
        3 => LicenseStatus.expired,
        4 => LicenseStatus.suspended,
        _ => LicenseStatus.active,
      };
}
