# PowerStation

**Offline-First, Multi-Tenant Electricity Billing, Field Meter Reading, Cash Collection & Thermal Receipt Platform** built for private commercial power stations in Yemen.

## Overview

PowerStation enables field collectors and office staff to read meters, compute exact Yemeni Rial bills (with zero rounding), collect full/partial/advance payments, and print Arabic thermal receipts with zero internet dependency—while synchronizing deterministically into a multi-tenant ASP.NET Core + SQL Server backend with strict custody, anti-fraud, and remote admin monitoring.

## Monorepo Layout

```text
PowerStation/
├── AGENTS.md        # Master architecture, domain invariants & engineering constitution
├── docs/            # Architecture Decision Records (ADRs) & design specs
├── backend/         # ASP.NET Core Web API (.NET 10 LTS) — Clean Architecture
│   ├── src/
│   │   ├── PowerStation.Domain/         # Pure C# entities, byte enums, DomainException
│   │   ├── PowerStation.Application/    # Feature-sliced handlers, Tariff Engine, Sync Engine, Normalizer
│   │   ├── PowerStation.Infrastructure/ # EF Core + SQL Server, Global Tenant Filters, JWT/BCrypt
│   │   └── PowerStation.API/            # Thin /api/v1 controllers, Unified Envelope, Swagger, Rate Limiter
│   └── tests/
│       ├── PowerStation.Domain.Tests/
│       ├── PowerStation.Application.Tests/
│       └── PowerStation.Integration.Tests/
└── mobile/          # Flutter Offline-First App (Drift + Riverpod) — Upcoming (Step 2.4)
```

## Tech Stack

- **Backend:** `.NET 10 (LTS)`, C# 14, ASP.NET Core Web API, Clean Architecture
- **Persistence:** Entity Framework Core 10 + SQL Server (`TINYINT` enums, `BIGINT` exact YER money, `decimal(12,2)` kWh readings, Global Multi-Tenancy Query Filters)
- **Security & API:** JWT Bearer (15-min access + rotating hashed refresh tokens), BCrypt (work factor 11), built-in Rate Limiting, 100% Arabic Unified JSON Response Envelope, Swagger UI (Development)
- **Testing:** xUnit, FluentAssertions, NSubstitute, `WebApplicationFactory` on isolated `MSSQLLocalDB` databases + automated Clean Architecture Guard Tests (**86/86 passing**)
- **Mobile (Upcoming):** Flutter, Drift (SQLite), Riverpod, Freezed, Bluetooth ESC/POS 1-bit Arabic Bitmap thermal printing

## Getting Started (Local Development)

### Prerequisites
- [.NET 10 SDK](https://dotnet.microsoft.com/download/dotnet/10.0)
- SQL Server LocalDB (`MSSQLLocalDB`) or SQL Server instance

### Build & Run All Tests
```powershell
cd backend
dotnet build
dotnet test
```

### Run the API Locally
```powershell
cd backend
dotnet run --project src/PowerStation.API
```

In `Development` mode, the API automatically applies pending EF Core migrations and seeds sample station data:
- **Swagger UI:** http://localhost:5120/swagger
- **Health Check:** http://localhost:5120/api/v1/health
- **Seeded Dev Admin:** Phone `777000001` | Password `Admin@1234`
- **Seeded Dev Employee:** Phone `777000002` | Password `Emp@1234`
