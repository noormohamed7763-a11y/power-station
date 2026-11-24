using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace PowerStation.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class Phase3FieldHardening : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<DateTime>(
                name: "PhoneUpdatedAtUtc",
                table: "Subscribers",
                type: "datetime2",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "PreviousPhone",
                table: "Subscribers",
                type: "varchar(15)",
                unicode: false,
                maxLength: 15,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "AnomalyNotes",
                table: "MeterReadings",
                type: "nvarchar(500)",
                maxLength: 500,
                nullable: true);

            migrationBuilder.AddColumn<byte>(
                name: "AnomalyType",
                table: "MeterReadings",
                type: "tinyint",
                nullable: false,
                defaultValue: (byte)0);

            migrationBuilder.CreateTable(
                name: "MeterReplacements",
                columns: table => new
                {
                    Id = table.Column<long>(type: "bigint", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    ClientUuid = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    SubscriberId = table.Column<long>(type: "bigint", nullable: false),
                    OldMeterNumber = table.Column<string>(type: "nvarchar(60)", maxLength: 60, nullable: false),
                    NewMeterNumber = table.Column<string>(type: "nvarchar(60)", maxLength: 60, nullable: false),
                    ReplacementType = table.Column<byte>(type: "tinyint", nullable: false),
                    OldMeterFinalReading = table.Column<decimal>(type: "decimal(12,2)", precision: 12, scale: 2, nullable: false),
                    NewMeterInitialReading = table.Column<decimal>(type: "decimal(12,2)", precision: 12, scale: 2, nullable: false),
                    ReplacedByUserId = table.Column<long>(type: "bigint", nullable: false),
                    DeviceId = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    Reason = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: false),
                    ReplacedAtUtc = table.Column<DateTime>(type: "datetime2", nullable: false),
                    SyncedAtUtc = table.Column<DateTime>(type: "datetime2", nullable: false),
                    StationId = table.Column<long>(type: "bigint", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_MeterReplacements", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "SubscriberPhoneHistory",
                columns: table => new
                {
                    Id = table.Column<long>(type: "bigint", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    ClientUuid = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    SubscriberId = table.Column<long>(type: "bigint", nullable: false),
                    OldPhone = table.Column<string>(type: "varchar(20)", unicode: false, maxLength: 20, nullable: false),
                    NewPhone = table.Column<string>(type: "varchar(15)", unicode: false, maxLength: 15, nullable: false),
                    ChangedByUserId = table.Column<long>(type: "bigint", nullable: false),
                    DeviceId = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    Reason = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: false),
                    ChangedAtUtc = table.Column<DateTime>(type: "datetime2", nullable: false),
                    SyncedAtUtc = table.Column<DateTime>(type: "datetime2", nullable: false),
                    StationId = table.Column<long>(type: "bigint", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_SubscriberPhoneHistory", x => x.Id);
                });

            migrationBuilder.CreateIndex(
                name: "IX_Subscribers_StationId_PreviousPhone",
                table: "Subscribers",
                columns: new[] { "StationId", "PreviousPhone" });

            migrationBuilder.CreateIndex(
                name: "IX_MeterReadings_StationId_AnomalyType_ReadAtUtc",
                table: "MeterReadings",
                columns: new[] { "StationId", "AnomalyType", "ReadAtUtc" },
                descending: new[] { false, false, true });

            migrationBuilder.CreateIndex(
                name: "IX_MeterReplacements_ClientUuid",
                table: "MeterReplacements",
                column: "ClientUuid",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_MeterReplacements_StationId_SubscriberId_ReplacedAtUtc",
                table: "MeterReplacements",
                columns: new[] { "StationId", "SubscriberId", "ReplacedAtUtc" },
                descending: new[] { false, false, true });

            migrationBuilder.CreateIndex(
                name: "IX_SubscriberPhoneHistory_ClientUuid",
                table: "SubscriberPhoneHistory",
                column: "ClientUuid",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_SubscriberPhoneHistory_StationId_SubscriberId_ChangedAtUtc",
                table: "SubscriberPhoneHistory",
                columns: new[] { "StationId", "SubscriberId", "ChangedAtUtc" },
                descending: new[] { false, false, true });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "MeterReplacements");

            migrationBuilder.DropTable(
                name: "SubscriberPhoneHistory");

            migrationBuilder.DropIndex(
                name: "IX_Subscribers_StationId_PreviousPhone",
                table: "Subscribers");

            migrationBuilder.DropIndex(
                name: "IX_MeterReadings_StationId_AnomalyType_ReadAtUtc",
                table: "MeterReadings");

            migrationBuilder.DropColumn(
                name: "PhoneUpdatedAtUtc",
                table: "Subscribers");

            migrationBuilder.DropColumn(
                name: "PreviousPhone",
                table: "Subscribers");

            migrationBuilder.DropColumn(
                name: "AnomalyNotes",
                table: "MeterReadings");

            migrationBuilder.DropColumn(
                name: "AnomalyType",
                table: "MeterReadings");
        }
    }
}
