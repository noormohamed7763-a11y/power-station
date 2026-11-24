using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace PowerStation.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class InitialMvpCreate : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "BillingCycles",
                columns: table => new
                {
                    Id = table.Column<long>(type: "bigint", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    CycleName = table.Column<string>(type: "nvarchar(150)", maxLength: 150, nullable: false),
                    LockedKwhPrice = table.Column<long>(type: "bigint", nullable: false),
                    IsClosed = table.Column<bool>(type: "bit", nullable: false),
                    StartedAt = table.Column<DateTime>(type: "datetime2", nullable: false),
                    ClosedAt = table.Column<DateTime>(type: "datetime2", nullable: true),
                    StationId = table.Column<long>(type: "bigint", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_BillingCycles", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "CashSettlements",
                columns: table => new
                {
                    Id = table.Column<long>(type: "bigint", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    EmployeeUserId = table.Column<long>(type: "bigint", nullable: false),
                    ApprovedByAdminId = table.Column<long>(type: "bigint", nullable: false),
                    TotalCollectedAmount = table.Column<long>(type: "bigint", nullable: false),
                    ReceiptsCount = table.Column<int>(type: "int", nullable: false),
                    Notes = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: true),
                    SettledAtUtc = table.Column<DateTime>(type: "datetime2", nullable: false),
                    StationId = table.Column<long>(type: "bigint", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_CashSettlements", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "Invoices",
                columns: table => new
                {
                    Id = table.Column<long>(type: "bigint", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    SubscriberId = table.Column<long>(type: "bigint", nullable: false),
                    MeterReadingId = table.Column<long>(type: "bigint", nullable: false),
                    BillingCycleId = table.Column<long>(type: "bigint", nullable: false),
                    AppliedUnitPrice = table.Column<long>(type: "bigint", nullable: false),
                    ConsumptionAmount = table.Column<long>(type: "bigint", nullable: false),
                    FixedFees = table.Column<long>(type: "bigint", nullable: false),
                    TotalInvoiceAmount = table.Column<long>(type: "bigint", nullable: false),
                    CreatedAtUtc = table.Column<DateTime>(type: "datetime2", nullable: false),
                    StationId = table.Column<long>(type: "bigint", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Invoices", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "LedgerEntries",
                columns: table => new
                {
                    Id = table.Column<long>(type: "bigint", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    SubscriberId = table.Column<long>(type: "bigint", nullable: false),
                    EntryType = table.Column<byte>(type: "tinyint", nullable: false),
                    ReferenceId = table.Column<long>(type: "bigint", nullable: true),
                    Amount = table.Column<long>(type: "bigint", nullable: false),
                    BalanceAfter = table.Column<long>(type: "bigint", nullable: false),
                    CreatedByUserId = table.Column<long>(type: "bigint", nullable: false),
                    Description = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: false),
                    CreatedAtUtc = table.Column<DateTime>(type: "datetime2", nullable: false),
                    StationId = table.Column<long>(type: "bigint", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_LedgerEntries", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "MeterReadings",
                columns: table => new
                {
                    Id = table.Column<long>(type: "bigint", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    ClientUuid = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    SubscriberId = table.Column<long>(type: "bigint", nullable: false),
                    BillingCycleId = table.Column<long>(type: "bigint", nullable: false),
                    ReadByUserId = table.Column<long>(type: "bigint", nullable: false),
                    DeviceId = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    PreviousReading = table.Column<decimal>(type: "decimal(12,2)", precision: 12, scale: 2, nullable: false),
                    CurrentReading = table.Column<decimal>(type: "decimal(12,2)", precision: 12, scale: 2, nullable: false),
                    Consumption = table.Column<decimal>(type: "decimal(12,2)", precision: 12, scale: 2, nullable: false),
                    ReadingStatus = table.Column<byte>(type: "tinyint", nullable: false),
                    Notes = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: true),
                    ReadAtUtc = table.Column<DateTime>(type: "datetime2", nullable: false),
                    SyncedAtUtc = table.Column<DateTime>(type: "datetime2", nullable: false),
                    StationId = table.Column<long>(type: "bigint", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_MeterReadings", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "Payments",
                columns: table => new
                {
                    Id = table.Column<long>(type: "bigint", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    ClientReceiptUuid = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    LocalReceiptCode = table.Column<string>(type: "nvarchar(60)", maxLength: 60, nullable: false),
                    SubscriberId = table.Column<long>(type: "bigint", nullable: false),
                    CollectedByUserId = table.Column<long>(type: "bigint", nullable: false),
                    DeviceId = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    SettlementId = table.Column<long>(type: "bigint", nullable: true),
                    AmountPaid = table.Column<long>(type: "bigint", nullable: false),
                    PrintCount = table.Column<int>(type: "int", nullable: false),
                    Status = table.Column<byte>(type: "tinyint", nullable: false),
                    CancellationRequestedByUserId = table.Column<long>(type: "bigint", nullable: true),
                    CancellationApprovedByAdminId = table.Column<long>(type: "bigint", nullable: true),
                    CancellationReason = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: true),
                    CancelledAtUtc = table.Column<DateTime>(type: "datetime2", nullable: true),
                    CollectedAtUtc = table.Column<DateTime>(type: "datetime2", nullable: false),
                    SyncedAtUtc = table.Column<DateTime>(type: "datetime2", nullable: false),
                    StationId = table.Column<long>(type: "bigint", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Payments", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "RefreshTokens",
                columns: table => new
                {
                    Id = table.Column<long>(type: "bigint", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    UserId = table.Column<long>(type: "bigint", nullable: false),
                    StationId = table.Column<long>(type: "bigint", nullable: false),
                    TokenHash = table.Column<string>(type: "nvarchar(128)", maxLength: 128, nullable: false),
                    ExpiresAtUtc = table.Column<DateTime>(type: "datetime2", nullable: false),
                    CreatedAtUtc = table.Column<DateTime>(type: "datetime2", nullable: false),
                    RevokedAtUtc = table.Column<DateTime>(type: "datetime2", nullable: true),
                    ReplacedByTokenHash = table.Column<string>(type: "nvarchar(128)", maxLength: 128, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_RefreshTokens", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "Stations",
                columns: table => new
                {
                    Id = table.Column<long>(type: "bigint", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    Name = table.Column<string>(type: "nvarchar(200)", maxLength: 200, nullable: false),
                    Phone = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    Address = table.Column<string>(type: "nvarchar(400)", maxLength: 400, nullable: false),
                    DefaultKwhPrice = table.Column<long>(type: "bigint", nullable: false),
                    WeeklyFixedFee = table.Column<long>(type: "bigint", nullable: false),
                    MinimumCharge = table.Column<long>(type: "bigint", nullable: false),
                    DisconnectionThreshold = table.Column<long>(type: "bigint", nullable: false),
                    MaxOverdueWeeks = table.Column<int>(type: "int", nullable: false),
                    MaxOfflineCashLimit = table.Column<long>(type: "bigint", nullable: true),
                    MaxOfflineHoursLimit = table.Column<int>(type: "int", nullable: true),
                    LicenseExpiresAt = table.Column<DateTime>(type: "datetime2", nullable: false),
                    IsActive = table.Column<bool>(type: "bit", nullable: false),
                    CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Stations", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "Subscribers",
                columns: table => new
                {
                    Id = table.Column<long>(type: "bigint", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    ZoneId = table.Column<long>(type: "bigint", nullable: false),
                    SubscriptionPlanId = table.Column<long>(type: "bigint", nullable: false),
                    RouteSequence = table.Column<int>(type: "int", nullable: false),
                    FullName = table.Column<string>(type: "nvarchar(200)", maxLength: 200, nullable: false),
                    NormalizedName = table.Column<string>(type: "nvarchar(200)", maxLength: 200, nullable: false),
                    Phone = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    MeterNumber = table.Column<string>(type: "nvarchar(60)", maxLength: 60, nullable: false),
                    LastMeterReading = table.Column<decimal>(type: "decimal(12,2)", precision: 12, scale: 2, nullable: false),
                    CachedBalance = table.Column<long>(type: "bigint", nullable: false),
                    ServiceStatus = table.Column<byte>(type: "tinyint", nullable: false),
                    UpdatedAt = table.Column<DateTime>(type: "datetime2", nullable: false),
                    CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false),
                    StationId = table.Column<long>(type: "bigint", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Subscribers", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "SubscriptionPlans",
                columns: table => new
                {
                    Id = table.Column<long>(type: "bigint", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    Name = table.Column<string>(type: "nvarchar(150)", maxLength: 150, nullable: false),
                    PlanType = table.Column<byte>(type: "tinyint", nullable: false),
                    CustomKwhPrice = table.Column<long>(type: "bigint", nullable: true),
                    FixedWeeklyAmount = table.Column<long>(type: "bigint", nullable: true),
                    WeeklyFixedFee = table.Column<long>(type: "bigint", nullable: false),
                    MinimumCharge = table.Column<long>(type: "bigint", nullable: false),
                    DiscountAmount = table.Column<long>(type: "bigint", nullable: false),
                    IsDefault = table.Column<bool>(type: "bit", nullable: false),
                    IsActive = table.Column<bool>(type: "bit", nullable: false),
                    StationId = table.Column<long>(type: "bigint", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_SubscriptionPlans", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "Users",
                columns: table => new
                {
                    Id = table.Column<long>(type: "bigint", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    FullName = table.Column<string>(type: "nvarchar(200)", maxLength: 200, nullable: false),
                    Phone = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    PasswordHash = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: false),
                    Role = table.Column<byte>(type: "tinyint", nullable: false),
                    LastSyncAt = table.Column<DateTime>(type: "datetime2", nullable: true),
                    IsActive = table.Column<bool>(type: "bit", nullable: false),
                    CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false),
                    StationId = table.Column<long>(type: "bigint", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Users", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "Zones",
                columns: table => new
                {
                    Id = table.Column<long>(type: "bigint", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    Name = table.Column<string>(type: "nvarchar(150)", maxLength: 150, nullable: false),
                    SortOrder = table.Column<int>(type: "int", nullable: false),
                    StationId = table.Column<long>(type: "bigint", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Zones", x => x.Id);
                });

            migrationBuilder.CreateIndex(
                name: "IX_BillingCycles_StationId_IsClosed",
                table: "BillingCycles",
                columns: new[] { "StationId", "IsClosed" });

            migrationBuilder.CreateIndex(
                name: "IX_CashSettlements_StationId_EmployeeUserId_SettledAtUtc",
                table: "CashSettlements",
                columns: new[] { "StationId", "EmployeeUserId", "SettledAtUtc" });

            migrationBuilder.CreateIndex(
                name: "IX_Invoices_MeterReadingId",
                table: "Invoices",
                column: "MeterReadingId",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_Invoices_StationId_SubscriberId_BillingCycleId",
                table: "Invoices",
                columns: new[] { "StationId", "SubscriberId", "BillingCycleId" });

            migrationBuilder.CreateIndex(
                name: "IX_LedgerEntries_StationId_SubscriberId_Id",
                table: "LedgerEntries",
                columns: new[] { "StationId", "SubscriberId", "Id" },
                descending: new[] { false, false, true });

            migrationBuilder.CreateIndex(
                name: "IX_MeterReadings_ClientUuid",
                table: "MeterReadings",
                column: "ClientUuid",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_MeterReadings_StationId_SubscriberId_BillingCycleId",
                table: "MeterReadings",
                columns: new[] { "StationId", "SubscriberId", "BillingCycleId" });

            migrationBuilder.CreateIndex(
                name: "IX_Payments_ClientReceiptUuid",
                table: "Payments",
                column: "ClientReceiptUuid",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_Payments_StationId_CollectedByUserId_SettlementId",
                table: "Payments",
                columns: new[] { "StationId", "CollectedByUserId", "SettlementId" },
                filter: "[Status] IN (1, 2)");

            migrationBuilder.CreateIndex(
                name: "IX_RefreshTokens_TokenHash",
                table: "RefreshTokens",
                column: "TokenHash",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_RefreshTokens_UserId_RevokedAtUtc",
                table: "RefreshTokens",
                columns: new[] { "UserId", "RevokedAtUtc" });

            migrationBuilder.CreateIndex(
                name: "IX_Subscribers_StationId_MeterNumber",
                table: "Subscribers",
                columns: new[] { "StationId", "MeterNumber" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_Subscribers_StationId_NormalizedName",
                table: "Subscribers",
                columns: new[] { "StationId", "NormalizedName" });

            migrationBuilder.CreateIndex(
                name: "IX_Subscribers_StationId_Phone",
                table: "Subscribers",
                columns: new[] { "StationId", "Phone" });

            migrationBuilder.CreateIndex(
                name: "IX_Subscribers_StationId_ZoneId_RouteSequence",
                table: "Subscribers",
                columns: new[] { "StationId", "ZoneId", "RouteSequence" });

            migrationBuilder.CreateIndex(
                name: "IX_SubscriptionPlans_StationId_Name",
                table: "SubscriptionPlans",
                columns: new[] { "StationId", "Name" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_Users_StationId_Phone",
                table: "Users",
                columns: new[] { "StationId", "Phone" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_Zones_StationId_Name",
                table: "Zones",
                columns: new[] { "StationId", "Name" },
                unique: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "BillingCycles");

            migrationBuilder.DropTable(
                name: "CashSettlements");

            migrationBuilder.DropTable(
                name: "Invoices");

            migrationBuilder.DropTable(
                name: "LedgerEntries");

            migrationBuilder.DropTable(
                name: "MeterReadings");

            migrationBuilder.DropTable(
                name: "Payments");

            migrationBuilder.DropTable(
                name: "RefreshTokens");

            migrationBuilder.DropTable(
                name: "Stations");

            migrationBuilder.DropTable(
                name: "Subscribers");

            migrationBuilder.DropTable(
                name: "SubscriptionPlans");

            migrationBuilder.DropTable(
                name: "Users");

            migrationBuilder.DropTable(
                name: "Zones");
        }
    }
}
