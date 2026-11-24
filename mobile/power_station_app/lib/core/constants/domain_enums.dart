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
