# PowerStation — Master Architecture, Domain & Agent Engineering Constitution (`AGENTS.md`)

> **MANDATORY INSTRUCTION FOR AI CODING AGENTS:**
> Read this entire document before creating any folder, file, or code. Every architectural boundary, accounting invariant, security control, and testing gate defined here is **non-negotiable**. Never skip tests, never violate Clean Architecture dependency direction, and never implement features from future phases unless explicitly instructed in the current prompt.

---

## 1. Project Identity & Yemeni Operational Context

**PowerStation** is an **Offline-First, Multi-Tenant** electricity billing, field meter reading, cash collection, and thermal receipt printing platform designed specifically for private commercial power stations in Yemen.

### Real-World Operating Conditions (Design Constraints)
1. **Intermittent / Absent Connectivity:** Field collectors walk through narrow alleys and neighborhoods with weak 3G/4G or zero internet. All field operations (reading, calculating bills, searching subscribers, collecting cash, printing receipts) MUST execute locally in **< 50ms** with zero network dependency.
2. **On-the-Spot Street Collection:** Collectors frequently encounter subscribers in the street who ask for their balance, pay immediately (full or partial), and expect an instant printed thermal receipt on the spot—even if the meter was just read seconds earlier offline.
3. **Dual Device Usage (Single Responsive App):** The same Flutter application runs on budget Android smartphones in the field AND on tablets/phones at the station's collection office.
4. **Strict Financial Accountability:** The station owner monitors all employees remotely from their phone (live cash custody per employee, sync status, readings count, anomaly alerts, and cash settlement approvals) without needing to visit the office.
5. **Commercial Scalability (SaaS & Lifetime Ready):** Built initially for one power station, architected from Day 1 with strict `StationId` multi-tenancy and hybrid licensing so it can be sold to any power station without code changes.

---

## 2. Repository Structure & Naming Conventions (Monorepo)

Root folder name: **`PowerStation`** (no spaces, no Arabic characters in paths or identifiers).

```text
PowerStation/
├── AGENTS.md                                  # This master engineering constitution
├── docs/                                      # Phase 1 design specs & ADRs (Markdown)
├── backend/                                   # ASP.NET Core Web API (.NET 10 LTS)
│   ├── Directory.Build.props                  # Enforces Nullable, TreatWarningsAsErrors, LangVersion
│   ├── PowerStation.sln
│   ├── src/
│   │   ├── PowerStation.Domain/               # Pure C# Entities, ValueObjects, Enums, DomainException (ZERO NuGet deps)
│   │   ├── PowerStation.Application/          # Feature-Sliced Use Cases, Interfaces, Tariff Engine, Sync Engine, Normalizers
│   │   ├── PowerStation.Infrastructure/       # EF Core + SQL Server, Global Tenant Filters, JWT Auth, Repositories
│   │   └── PowerStation.API/                  # Thin Controllers, Unified Response Envelope, Global Exception Middleware, DI Extensions
│   └── tests/
│       ├── PowerStation.Domain.Tests/         # xUnit + FluentAssertions
│       ├── PowerStation.Application.Tests/    # xUnit + FluentAssertions + NSubstitute
│       └── PowerStation.Integration.Tests/    # xUnit + WebApplicationFactory + Isolated Test DB
└── mobile/                                    # Created in Step 2.4
    └── power_station_app/                     # Flutter (snake_case package name)
        ├── analysis_options.yaml              # Strict lints (strict-casts, strict-raw-types)
        ├── lib/
        │   ├── core/                          # Yemeni normalizers, Rial formatters, Bluetooth ESC/POS Bitmap printer, theme
        │   ├── database/                      # Drift (SQLite) tables, DAOs, indexed queries
        │   ├── sync/                          # Event-driven background sync, exponential backoff, offline cap guardrail
        │   └── features/
        │       ├── auth/
        │       ├── field_reading/
        │       ├── collection/
        │       ├── subscribers/
        │       └── admin_dashboard/
        └── test/                              # Unit, local DB (in-memory SQLite), and widget tests
```

---

## 3. Phased Execution Roadmap & Strict Scope Guardrails

**NEVER build future-phase features prematurely.** Respect the exact phase boundaries:

| Phase | Scope | Explicit Deferrals (DO NOT BUILD YET) |
| :--- | :--- | :--- |
| **Phase 2 (MVP Core)** | Core Clean Architecture Backend + Flutter Offline-First App: Multi-tenant `Station`, `User` (Admin/Employee), `SubscriptionPlan` (Standard + Custom), `Zone`, `Subscriber`, `BillingCycle`, `MeterReading`, `Invoice`, `Payment` (with Pending Cancellation + PrintCount), Immutable `LedgerEntry`, `CashSettlement`, Extra Fees, Dual Disconnection Criteria, Silent Auto-Sync, Thermal Arabic Bitmap Printing, Admin Remote Dashboard. | NO Meter Photos (deferred for speed). NO Phone Change History table. NO Meter Replacement workflow. NO SMS Gateway. NO Excel Import. |
| **Phase 3 (Field Hardening)** | `SubscriberPhoneHistory` + `PreviousPhone` offline search + `PhoneUpdatedAt` LWW conflict resolution; `MeterReplacements` (burnt meters / `9999 -> 0000` rollover); Statistical Consumption Anomaly Detection (sharp drops/spikes). | NO SMS Gateway yet. |
| **Phase 4 (Automation)** | `SmsOutbox` priority queue + Economical `Android SMS Gateway` app with randomized anti-spam throttling (`15–25s`) & Dual-SIM balancing; Excel Bulk Subscriber Onboarding Import with preview & validation. | — |
| **Phase 5 (Commercial & Prod)** | Hybrid Licensing enforcement (7-day grace period), Dockerized Linux VPS deployment (`ASP.NET Core` + `SQL Server`), HTTPS/SSL hardening, Automated Encrypted Off-Site Daily Backups. | — |
| **Future Backlog** | Compressed Meter Photos (`< 150KB`), Dual Day/Night (Solar/Diesel) Tariff Strategy. | Architecture must stay open for these via DI/Strategy Pattern without current implementation. |

---

## 4. Backend Architecture & Strict C# / .NET Rules

### 4.1 Clean Architecture Dependency Rule
* `PowerStation.Domain` -> **Depends on NOTHING.** Zero NuGet packages, zero EF Core attributes, zero ASP.NET references.
* `PowerStation.Application` -> Depends ONLY on `PowerStation.Domain` (plus lightweight abstractions/validation packages if strictly needed). Never references `Infrastructure` or `SQL Server`.
* `PowerStation.Infrastructure` -> Depends on `PowerStation.Application` (and transitively `Domain`). Implements all `I*Repository`, `IUnitOfWork`, `ITokenService`, and `DbContext`.
* `PowerStation.API` -> Composition root. Depends on `Application` and `Infrastructure` strictly for DI wiring and thin HTTP routing.

### 4.2 Mandatory C# Coding Standards
1. **Project Properties (`backend/Directory.Build.props`):**
   ```xml
   <Project>
     <PropertyGroup>
       <TargetFramework>net10.0</TargetFramework>
       <Nullable>enable</Nullable>
       <ImplicitUsings>enable</ImplicitUsings>
       <TreatWarningsAsErrors>true</TreatWarningsAsErrors>
       <AnalysisLevel>latest</AnalysisLevel>
     </PropertyGroup>
   </Project>
   ```
2. **Encapsulation & Immutability:**
   * Mark all concrete classes `sealed` by default unless explicitly designed for inheritance.
   * Domain entities MUST have `private set` on all properties, private parameterless constructors for EF Core, and expose intent-revealing domain methods (`ApplyLedgerMovement`, `RequestCancellation`, `ApproveCancellation`, `AssignToSettlement`). Never expose anemic public setters.
   * Use `sealed record` for all DTOs, Commands, Queries, and Value Objects.
3. **Result Pattern:**
   * Use `Result` and `Result<T>` in `Application` for expected business/validation outcomes.
   * Throw `DomainException` inside `Domain` ONLY when a core invariant is violated.
4. **Zero Magic Strings / Magic Numbers:**
   * All roles, statuses, entry types, error codes, and config keys MUST be strongly-typed `enum`s or `const` classes (e.g., `ErrorCodes.OfflineCashLimitExceeded`).
5. **Async Discipline:**
   * Every async method MUST accept `CancellationToken ct = default` and forward it to every EF Core / IO call.
   * Never use `.Result`, `.Wait()`, or `async void`.
6. **Modular DI Extensions (Clean `Program.cs`):**
   * `Program.cs` MUST remain concise and readable (< 60 lines).
   * Every layer and extensible subsystem MUST register via dedicated extension methods:
     * `builder.Services.AddApplicationServices()`
     * `builder.Services.AddTariffStrategies()` (Strategy Pattern for `ITariffCalculator`)
     * `builder.Services.AddInfrastructureServices(builder.Configuration)`
     * `builder.Services.AddApiServices(builder.Configuration)`
7. **Feature-Sliced Application Layout:**
   * Group handlers, DTOs, and validators by business capability inside `PowerStation.Application/Features/` (`Auth`, `Sync`, `Billing`, `Custody`, `Subscribers`, `Admin`).
8. **Global Multi-Tenancy Query Filter:**
   * Inject `ICurrentTenantProvider` (resolved from JWT `station_id` claim) into `AppDbContext`.
   * Apply EF Core `HasQueryFilter(e => e.StationId == _tenantProvider.StationId)` automatically to EVERY tenant-scoped entity so cross-station data leakage is structurally impossible.

### 4.3 Advanced C# 14 / .NET 10 Craftsmanship Standards
* **Precision Value Types (`readonly record struct`):** Use `readonly record struct` for small, short-lived, non-polymorphic value containers (e.g., `TariffCalculationInput`, `TariffCalculationResult`, `RefreshTokenValidationResult`) to eliminate heap allocations; keep larger HTTP DTOs and commands as `sealed record`.
* **Minimal Enum Storage & Validation:** Declare every domain/application `enum` with explicit `: byte` underlying type (matching SQL `TINYINT`) and validate untrusted external enum values with `Enum.IsDefined(...)` before use.
* **Immutable Collection Contracts & O(1) Frozen Lookups:** Expose `IReadOnlyList<T>` / `IReadOnlyCollection<T>` on DTOs and repository contracts, use modern C# collection expressions (`[]`), pre-size `List<T>(capacity)` in known-size batch loops, and use `FrozenDictionary<TKey, TValue>` for startup-registered strategy/lookup maps.
* **Zero-Allocation Hot Paths:** Use `ReadOnlySpan<char>` with `stackalloc char[...]` (<= 256 chars, with graceful heap fallback) for text/phone/digit normalizers (`YemeniDataNormalizer`).
* **EF Core Read Efficiency & Deterministic Time:** Apply `.AsNoTracking()` on all read-only repository queries, push aggregations/filtering to SQL Server, and flow all business/API timestamps through `IDateTimeProvider` (never stray `DateTime.UtcNow`).
* **Guards & Cohesive Control Flow:** Use built-in .NET throw helpers (`ArgumentNullException.ThrowIfNull`, etc.) for internal programming contracts while preserving Arabic `DomainException` / `Result.Failure` for user-facing rules; flatten nested conditionals with early returns, `switch` expressions, and pattern matching.

---

## 5. Mobile & Tablet Architecture & Strict Flutter / Dart Rules

### 5.1 Architecture & Packages
* **Pattern:** Feature-Sliced Clean Architecture (`data`, `domain`, `presentation` per feature).
* **State Management:** `Riverpod` (`Notifier` / `AsyncNotifier`). Zero business logic inside `Widget` classes.
* **Local Storage:** `Drift` (SQLite) with strict compile-time typed queries and composite indexes.
* **Immutability:** `Freezed` for all domain models and state classes.
* **Secure Storage:** `flutter_secure_storage` (Android Keystore) for JWT/Refresh tokens. Never store tokens in `SharedPreferences`.

### 5.2 Strict Dart Linting & Dart 3 Craftsmanship (`analysis_options.yaml`)
* Use `very_good_analysis` (or strict `flutter_lints`) with:
  * `strict-casts: true`
  * `strict-inference: true`
  * `strict-raw-types: true`
  * `avoid_dynamic_calls`, `prefer_const_constructors`, `prefer_final_locals`, `unawaited_futures`, `cancel_subscriptions`, `always_declare_return_types`, `use_super_parameters`
* **Modern Dart 3 Type Discipline:**
  * Mark concrete data, service, DAO, and repository classes `final class` by default.
  * Use `sealed class` for algebraic results (`AppResult<T>`) and state hierarchies with exhaustive `switch` expressions.
  * Expose immutable collections (`UnmodifiableListView` / `List.unmodifiable`) on public state; forbid `dynamic` everywhere except isolated JSON decoding helpers.
* Provide clean reusable Dart extensions in `lib/core/extensions/`:
  * `String.toYemeniPhone()`
  * `String.normalizeArabic()`
  * `String.normalizeDigits()`
  * `int.toYemeniRial()` (formats e.g. `14,500 ريال` with exact integers)

### 5.3 Field-Ready Arabic RTL & Responsive UI Rules
* **Full RTL (`Directionality.rtl`)** with high-contrast color palette optimized for readability under direct Yemeni sunlight (pure white surfaces, bold black primary text, semantic badges: Green = Paid/Synced, Orange = Warning/Stale Sync, Red = Overdue/Blocked).
* **Adaptive Layout:**
  * **Phone (`width < 600dp`):** Single-column layout with primary action buttons anchored in the bottom thumb zone for one-handed street operation.
  * **Office Tablet (`width >= 600dp`):** Split-View layout (fast search list on the right, live subscriber ledger & instant payment panel on the left).
* **Optional App Quick-Lock:** Disabled by default for maximum street speed; configurable in settings to enable a 4-digit PIN or biometric unlock.

---

## 6. Non-Negotiable Domain, Accounting & Anti-Fraud Invariants

Every rule below MUST be enforced in `Domain` / `Application` AND verified by automated tests:

### 6.1 Currency & Exact Arithmetic (Yemeni Rial)
* Store ALL monetary values as exact 64-bit signed integers (`long` in C#, `BIGINT` in SQL Server, `int` in Dart/SQLite).
* **STRICTLY NO ROUNDING:** Never round bills to the nearest 50 or 100 YER. Exact calculated amounts only (only standard integer truncation/midpoint rounding from `decimal kWh * long unitPrice` to exact `long` YER).
* Never use `float` or `double` for money or meter readings (`decimal` in C# for kWh readings).

### 6.2 Immutable Financial Ledger (`LedgerEntries`)
* **Never overwrite a subscriber's balance directly.**
* `Subscriber.CachedBalance` MUST ONLY change inside `Subscriber.ApplyLedgerMovement(...)` which atomically creates an append-only `LedgerEntry`:
  * **Positive (`+` Debit):** Increases debt (`OpeningBalance`, `WeeklyInvoiceDebit`, `ExtraFeeDebit`, `PaymentReversalDebit`, positive `ReadingAdjustment`).
  * **Negative (`-` Credit):** Decreases debt (`PaymentCredit`, negative `ReadingAdjustment`).
* **Sign Convention:**
  * `CachedBalance > 0` -> Subscriber owes money (مديونية).
  * `CachedBalance == 0` -> Settled.
  * `CachedBalance < 0` -> Credit balance / Overpayment / Advance payment (رصيد له يُخصم تلقائياً مستقبلاً).
* **Partial Payments & Overpayments:** Both are first-class supported workflows.
* **Extra Fees:** Support adding official extra fee ledger entries (e.g., reconnection fee after disconnection, maintenance/cable fee) with clear Arabic description.

### 6.3 Flexible Subscription Plans (`SubscriptionPlans`) & Extensible Tariff Engine
* Every subscriber is linked to a `SubscriptionPlan` (defaults to the station's Standard Unified kWh Plan).
* Supported plan types in MVP (via Strategy Pattern `ITariffCalculator`):
  1. **`StandardUnifiedKwh`:** `(Consumption * BillingCycle.LockedKwhPrice) + Plan.WeeklyFixedFee`, enforcing `Plan.MinimumCharge` if applicable.
  2. **`FixedFlatRate` (Ampere / المقطوعية):** Fixed weekly amount regardless of kWh consumption (meter reading optional/zero).
  3. **`CustomKwhRate`:** Uses subscriber plan's custom kWh price (e.g., workshops, bakeries, special discount rate).
  4. **`ExemptOrSubsidized`:** Mosques, charity centers, or fixed percentage/amount weekly subsidy.
* **Weekly Billing Cycle Lock (`BillingCycle`):** Each reading belongs to an open `BillingCycle` locking the week's kWh price across all neighborhoods fairly. Invoices store an immutable `AppliedUnitPrice` snapshot so future fuel/price hikes NEVER alter historical invoices.
* **Reading Status Rules:**
  * `Normal (1)`: `CurrentReading >= PreviousReading` strictly enforced. Consumption = `Current - Previous`.
  * `ClosedHouse (2)`: No consumption billed; apply weekly fixed fee only (no minimum charge penalty); `LastMeterReading` remains unchanged so next week captures the combined delta naturally.
  * `FaultyMeter (3)`: Estimate consumption using the subscriber's average of the last 4 normal readings (configurable/reviewable by Admin).

### 6.4 Dual Disconnection Criteria
A subscriber appears on the **Disconnection List (`كشف الفصل`)** if their service is `Active` AND **EITHER**:
1. `CachedBalance >= Station.DisconnectionThreshold` (when threshold > 0), **OR**
2. Unpaid overdue weeks `>= Station.MaxOverdueWeeks` (when > 0).
Paying enough to bring debt/overdue status below criteria removes them from the list automatically.

### 6.5 Strict Anti-Fraud, Attribution & Custody Controls
1. **Roles (Simplified & Clear):**
   * `Admin (1)`: Full control—creates/disables employee accounts (Name + Phone + Password), sets prices/plans/caps/disconnection thresholds, views live remote dashboard of ALL employees, approves cancellations, settles employee custody, manages extra fees & reading adjustments.
   * `Employee (2)`: Field reading, instant street/office collection, thermal receipt printing, subscriber lookup. Can view **ONLY their own cash custody**—NEVER other employees' custody or station-wide revenue.
2. **Flexible Multi-Device Login with Full Attribution:**
   * Auth uses **Employee Phone + Password** (no rigid single-device lock so a dead battery doesn't halt work).
   * EVERY `MeterReading` and `Payment` MUST stamp: `UserId` (printed as `المستلم: [FullName]`), `CollectedAtUtc` / `ReadAtUtc`, `SyncedAtUtc`, and `DeviceId`.
   * Generate collision-free `LocalReceiptCode` format combining user ID, short device hash, and monotonic local counter (e.g., `U3-A9-00142`).
   * **Instant Kill Switch:** When Admin sets `User.IsActive = false`, backend revokes refresh tokens immediately and rejects new requests; mobile app locks out on next connectivity while allowing pending offline receipts to upload for settlement.
3. **Payment Lifecycle State Machine (No Silent Deletion):**
   * `Active (1)` -> Counts toward employee custody and subscriber credit.
   * `PendingCancellation (2)` -> Employee submits cancellation request with mandatory `CancellationReason`. **Amount REMAINS in employee's custody** until Admin reviews the physical cancelled receipt.
   * `Cancelled (3)` -> Transition allowed **BY ADMIN ONLY**. Atomically posts a `PaymentReversalDebit` ledger entry restoring subscriber debt and removes amount from employee custody.
   * **Settlement Lock:** Once `Payment.SettlementId != null` (Admin approved a `CashSettlement` batch), the payment is permanently frozen—neither Employee nor Admin can cancel it.
4. **Original vs. Copy Receipt Tracking:**
   * First print: `PrintCount = 1` -> Receipt prints **`[نسخة أصلية]`**.
   * Any reprint: increments `PrintCount` -> Receipt prints **`[نسخة مكررة - رقم X]`**.
5. **Configurable Offline Caps (Optional per Station):**
   * `Station.MaxOfflineCashLimit` (`long?` — null = disabled) and `Station.MaxOfflineHoursLimit` (`int?` — null = disabled).
   * Evaluated locally on phone before allowing any new payment. If breached: **BLOCK new receipt printing** with a clear Arabic prompt to sync, while **KEEPING meter reading open** so field work never stalls.

---

## 7. Offline-First Sync Protocol, Clock Integrity & Conflict Resolution

### 7.1 Lightweight Text-Only Sync
* **Zero Media Overhead:** Sync payloads are pure JSON text/numbers (`~15–60 KB` per hundreds of records).
* **Event-Driven Silent Auto-Sync:**
  * Track a local `hasPendingChanges` dirty flag. Do NOT poll continuously when idle (saves battery & mobile data).
  * Trigger background sync automatically when connectivity returns AND dirty flag is true, using **Exponential Backoff** (`5s -> 15s -> 45s -> 120s`) on network failure.
  * Always provide a manual **"مزامنة الآن"** button with visible sync status badge (Green: fresh, Orange: stale hours, Red: offline cap reached).

### 7.2 Deterministic Street Billing & Write-Ahead Print
* The Flutter client runs the **exact same integer tariff calculation logic** as the backend using locally cached `local_session_config` and `local_subscription_plans`.
* **Write-Ahead Print Rule:** Always commit the `Payment` and local balance update into `Drift` SQLite **FIRST** before sending bytes to the Bluetooth printer. If Bluetooth disconnects mid-print, the payment is safely recorded and can be reprinted cleanly without duplication.

### 7.3 Server-Anchored Clock (Anti-Clock-Tampering)
* On every successful sync, store `serverTimeUtc` alongside the device's monotonic uptime (`Stopwatch` / `SystemClock.elapsedRealtime`).
* Compute offline elapsed hours using monotonic uptime—NOT wall-clock `DateTime.now()`—so an employee cannot bypass `MaxOfflineHoursLimit` by turning the phone's clock backward. Flag backward wall-clock anomalies to the Admin.

### 7.4 Deterministic Sync Push Pipeline (`POST /api/v1/sync/push`)
Execute the entire incoming batch inside a **single SQL Server `ACID` Transaction** in this exact order:
1. Validate active `User`, active `Station`, and valid license (with 7-day grace period).
2. *(Phase 3+)* Process `phoneUpdates` (LWW via timestamp).
3. *(Phase 3+)* Process `meterReplacements`.
4. Process `readings` (check `ClientUuid` for idempotency -> calculate consumption -> apply `ITariffCalculator` -> insert `MeterReading` & `Invoice` -> append `LedgerEntry`).
5. Process `payments` (check `ClientReceiptUuid` for idempotency -> insert `Payment` -> append negative `LedgerEntry`).
6. Update `User.LastSyncAt = DateTime.UtcNow`.
7. Commit transaction (or full rollback on unexpected error) and return confirmed UUIDs + `serverTimeUtc`.

### 7.5 Conflict Resolution Rules
1. **Network Retry Duplicate:** Existing `ClientUuid` / `ClientReceiptUuid` -> skip silently and return as acknowledged (`Idempotent Success`).
2. **Concurrent Offline Payments (Street + Office):** Accept BOTH payments as separate `LedgerEntries`. Surplus automatically becomes negative credit balance for next week. Zero money lost.
3. **Duplicate Weekly Reading for Same Meter:** First reading chronologically generates the `Invoice`; second reading in the same `BillingCycle` is flagged for Admin review without generating a duplicate invoice.
4. **Price Change Mid-Week:** All readings in the same `BillingCycle` use the cycle's `LockedKwhPrice`.

---

## 8. Database Schema Blueprint

### 8.1 SQL Server Tables (MVP Phase 2 — 11 Core Tables)
1. `Stations` (`Id`, `Name`, `Phone`, `Address`, `DefaultKwhPrice`, `WeeklyFixedFee`, `MinimumCharge`, `DisconnectionThreshold`, `MaxOverdueWeeks`, `MaxOfflineCashLimit`, `MaxOfflineHoursLimit`, `LicenseExpiresAt`, `IsActive`, `CreatedAt`)
2. `Users` (`Id`, `StationId`, `FullName`, `Phone`, `PasswordHash`, `Role`, `LastSyncAt`, `IsActive`, `CreatedAt`) — `UNIQUE(StationId, Phone)`
3. `SubscriptionPlans` (`Id`, `StationId`, `Name`, `PlanType`, `CustomKwhPrice`, `FixedWeeklyAmount`, `WeeklyFixedFee`, `MinimumCharge`, `DiscountAmount`, `IsDefault`, `IsActive`)
4. `Zones` (`Id`, `StationId`, `Name`, `SortOrder`) — `UNIQUE(StationId, Name)`
5. `Subscribers` (`Id`, `StationId`, `ZoneId`, `SubscriptionPlanId`, `RouteSequence`, `FullName`, `NormalizedName`, `Phone`, `MeterNumber`, `LastMeterReading`, `CachedBalance`, `ServiceStatus`, `UpdatedAt`, `CreatedAt`) — `UNIQUE(StationId, MeterNumber)` + Composite Indexes on `(StationId, Phone)`, `(StationId, NormalizedName)`, `(StationId, ZoneId, RouteSequence)`
6. `BillingCycles` (`Id`, `StationId`, `CycleName`, `LockedKwhPrice`, `IsClosed`, `StartedAt`, `ClosedAt`)
7. `MeterReadings` (`Id`, `ClientUuid [UNIQUE]`, `StationId`, `SubscriberId`, `BillingCycleId`, `ReadByUserId`, `DeviceId`, `PreviousReading`, `CurrentReading`, `Consumption`, `ReadingStatus`, `Notes`, `ReadAtUtc`, `SyncedAtUtc`)
8. `Invoices` (`Id`, `StationId`, `SubscriberId`, `MeterReadingId [UNIQUE]`, `BillingCycleId`, `AppliedUnitPrice`, `ConsumptionAmount`, `FixedFees`, `TotalInvoiceAmount`, `CreatedAtUtc`)
9. `CashSettlements` (`Id`, `StationId`, `EmployeeUserId`, `ApprovedByAdminId`, `TotalCollectedAmount`, `ReceiptsCount`, `Notes`, `SettledAtUtc`)
10. `Payments` (`Id`, `ClientReceiptUuid [UNIQUE]`, `LocalReceiptCode`, `StationId`, `SubscriberId`, `CollectedByUserId`, `DeviceId`, `SettlementId`, `AmountPaid`, `PrintCount`, `Status`, `CancellationRequestedByUserId`, `CancellationApprovedByAdminId`, `CancellationReason`, `CancelledAtUtc`, `CollectedAtUtc`, `SyncedAtUtc`) — Filtered Index on `(StationId, CollectedByUserId, SettlementId) WHERE Status IN (1, 2)`
11. `LedgerEntries` (`Id`, `StationId`, `SubscriberId`, `EntryType`, `ReferenceId`, `Amount`, `BalanceAfter`, `CreatedByUserId`, `Description`, `CreatedAtUtc`) — Index on `(StationId, SubscriberId, Id DESC)`

*(Phase 3 adds `SubscriberPhoneHistory`, `Subscribers.PreviousPhone`, `Subscribers.PhoneUpdatedAt`, and `MeterReplacements`. Phase 4 adds `SmsOutbox`.)*

### 8.2 Flutter Local SQLite Tables via Drift (5 Ultra-Light Tables)
1. `local_session_config` (station config, active cycle locked price, logged-in user info, device ID, receipt counter, `last_pulled_at_utc`, server clock offset)
2. `local_subscription_plans` (cached plans for identical offline calculation)
3. `local_subscribers` (indexed on `phone`, `meter_number`, `normalized_name`, and `zone_id + route_sequence`)
4. `local_readings_queue` (`client_uuid`, reading fields, `sync_status`)
5. `local_payments_queue` (`client_receipt_uuid`, payment fields, `print_count`, `sync_status`)

---

## 9. API Contract Standards & Security Controls

### 9.1 Unified JSON Response Envelope
Every endpoint under `/api/v1/...` MUST return this exact shape:
```json
{
  "success": true,
  "data": { },
  "error": null,
  "serverTimeUtc": "2026-11-24T01:30:00Z"
}
```
On failure:
```json
{
  "success": false,
  "data": null,
  "error": {
    "code": "PAYMENT_ALREADY_SETTLED",
    "message": "لا يمكن إلغاء سند تم تصفية عهدته مسبقاً."
  },
  "serverTimeUtc": "2026-11-24T01:30:00Z"
}
```

### 9.2 Security Baseline
* **Authentication:** Short-lived JWT Access Token (15 min) containing `sub` (UserId), `station_id`, `role`, and `name`, paired with rotating `RefreshToken` stored hashed in DB.
* **Password Hashing:** `Argon2id` or `BCrypt` (work factor >= 11). Never store plaintext or unsalted SHA hashes.
* **Rate Limiting:** Strict ASP.NET Core `RateLimiter` on `/api/v1/auth/login` and `/api/v1/sync/*`.
* **Global Exception Middleware:** Map `DomainException` -> HTTP `400`, unauthorized -> `401`, forbidden -> `403`, not found -> `404`, unexpected -> `500` (never leak stack traces in production).

---

## 10. Arabic / Yemeni Normalization & Thermal Printing Specs

### 10.1 Deterministic Normalization Rules (Must Be Identical in C# & Dart)
* **Digits:** Convert Eastern Arabic (`٠-٩`) and Persian (`۰-۹`) digits to ASCII (`0-9`).
* **Yemeni Phone:** Strip non-digits, strip leading `00967` or `967`, strip leading `0` if 10 digits starting with `07` -> canonical 9-digit string (`77xxxxxxx`, `78xxxxxxx`, `73xxxxxxx`, `71xxxxxxx`, `70xxxxxxx`).
* **Arabic Text (`NormalizedName`):** Strip diacritics (`\u064B-\u065F`) and tatweel (`\u0640`); map `أ / إ / آ -> ا`, `ة -> ه`, `ى -> ي`; collapse multiple spaces.

### 10.2 Bluetooth Thermal Printing (`58mm` & `80mm` ESC/POS)
* **NEVER send raw UTF-8/Arabic text bytes directly to cheap ESC/POS printers** (causes disconnected/reversed Arabic characters).
* **MANDATORY Approach:** Render the receipt layout off-screen (Canvas/Widget) into a crisp **1-bit high-contrast Monochrome Bitmap** (`384px` width for `58mm`, `576px` width for `80mm`), then transmit ESC/POS raster bit image commands over Bluetooth.
* **Mandatory Receipt Fields (Top to Bottom):**
  1. Station Name & Phone + Copy Badge (**`[نسخة أصلية]`** or **`[نسخة مكررة]`**).
  2. Receipt Code (`LocalReceiptCode`), Date & Exact Time.
  3. Subscriber Name, Meter Number, Zone.
  4. Previous Reading / Current Reading / Consumption (if billed), Previous Balance, **Amount Paid**, **Remaining Balance** *(plus subtle disclaimer if device is offline > 1 hour)*.
  5. Collector Attribution: **`المستلم: [Employee FullName]`**.

---

## 11. Testing Pyramid & Mandatory Quality Gates (Definition of Done)

An agent MUST NEVER mark any task complete until ALL checks pass:

1. **Automated Test Coverage Required Per Step:**
   * `PowerStation.Domain.Tests`: Exact YER ledger math (no rounding), partial/overpayment credit balance, extra fees, all 4 subscription plan types, payment state machine (`Active -> PendingCancellation -> Cancelled`, settlement lock, `PrintCount`), reading validation, license grace period.
   * `PowerStation.Application.Tests`: Sync idempotency (replaying same UUID batch 3x produces zero duplicates), concurrent offline payments preserving both credits, Yemeni phone/Arabic normalizers, dual disconnection criteria, custody calculation.
   * `PowerStation.Integration.Tests`: Real HTTP tests via `WebApplicationFactory`, JWT role enforcement (Employee blocked from Admin endpoints), Multi-Tenant isolation (Station A cannot read Station B), atomic transaction rollback on failure.
   * `mobile/power_station_app/test`: In-memory Drift DB search (`< 50ms`, Arabic/digit normalization), offline tariff calculation parity with backend, offline cash/hours cap guardrail blocking receipts while keeping reading open.
2. **Command-Line Verification Gate:**
   * Backend: `dotnet build --no-restore` and `dotnet test` -> **0 Errors, 0 Warnings, 100% Tests Passing**.
   * Mobile: `flutter analyze` and `flutter test` -> **0 Issues, 100% Tests Passing**.

---

## 12. Explicit Anti-Patterns (What the Agent Must NEVER Do)

* **NEVER** put EF Core attributes (`[Table]`, `[Key]`, `[Required]`) or NuGet packages inside `PowerStation.Domain`—use Fluent API `IEntityTypeConfiguration<T>` inside `PowerStation.Infrastructure` only.
* **NEVER** allow direct `DELETE` or `UPDATE` on `LedgerEntries` or printed `Payments` amounts.
* **NEVER** round Yemeni Rial bill totals to 50 or 100 YER.
* **NEVER** trust `StationId` sent in a request JSON body when a user is authenticated—ALWAYS extract `StationId` and `UserId` from the verified JWT claims.
* **NEVER** send raw Arabic strings to ESC/POS thermal printers—ALWAYS render to 1-bit monochrome Bitmap.
* **NEVER** block meter reading when offline cash/hours caps are exceeded—block ONLY new receipt printing.
* **NEVER** implement Phase 3/4/5 features (Meter Photos, SMS Gateway, Excel Import, Phone History) while executing Phase 2 MVP tasks.
* **NEVER** disable warnings, comment out failing tests, or use `dynamic` to bypass compiler checks.