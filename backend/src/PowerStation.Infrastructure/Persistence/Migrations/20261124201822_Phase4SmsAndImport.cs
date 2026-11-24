using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace PowerStation.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class Phase4SmsAndImport : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<int>(
                name: "ConsecutiveSmsFailures",
                table: "Stations",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.AddColumn<bool>(
                name: "IsSmsEnabled",
                table: "Stations",
                type: "bit",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<bool>(
                name: "IsSmsGatewayPaused",
                table: "Stations",
                type: "bit",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<DateTime>(
                name: "LastSmsGatewayHeartbeatUtc",
                table: "Stations",
                type: "datetime2",
                nullable: true);

            migrationBuilder.AddColumn<bool>(
                name: "SendPhoneChangeAlertToOldNumber",
                table: "Stations",
                type: "bit",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<string>(
                name: "SmsGatewayApiKeyHash",
                table: "Stations",
                type: "varchar(128)",
                unicode: false,
                maxLength: 128,
                nullable: true);

            migrationBuilder.CreateTable(
                name: "SmsOutbox",
                columns: table => new
                {
                    Id = table.Column<long>(type: "bigint", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    SubscriberId = table.Column<long>(type: "bigint", nullable: true),
                    RecipientPhone = table.Column<string>(type: "varchar(15)", unicode: false, maxLength: 15, nullable: false),
                    MessageBody = table.Column<string>(type: "nvarchar(320)", maxLength: 320, nullable: false),
                    MessageType = table.Column<byte>(type: "tinyint", nullable: false),
                    Priority = table.Column<byte>(type: "tinyint", nullable: false),
                    Status = table.Column<byte>(type: "tinyint", nullable: false),
                    AttemptCount = table.Column<int>(type: "int", nullable: false),
                    LastError = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: true),
                    ReferenceKey = table.Column<string>(type: "varchar(120)", unicode: false, maxLength: 120, nullable: true),
                    CreatedAtUtc = table.Column<DateTime>(type: "datetime2", nullable: false),
                    ClaimedAtUtc = table.Column<DateTime>(type: "datetime2", nullable: true),
                    SentAtUtc = table.Column<DateTime>(type: "datetime2", nullable: true),
                    StationId = table.Column<long>(type: "bigint", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_SmsOutbox", x => x.Id);
                });

            migrationBuilder.CreateIndex(
                name: "IX_Stations_SmsGatewayApiKeyHash",
                table: "Stations",
                column: "SmsGatewayApiKeyHash",
                unique: true,
                filter: "[SmsGatewayApiKeyHash] IS NOT NULL");

            migrationBuilder.CreateIndex(
                name: "IX_SmsOutbox_StationId_ReferenceKey",
                table: "SmsOutbox",
                columns: new[] { "StationId", "ReferenceKey" },
                unique: true,
                filter: "[ReferenceKey] IS NOT NULL");

            migrationBuilder.CreateIndex(
                name: "IX_SmsOutbox_StationId_Status_Priority_CreatedAtUtc",
                table: "SmsOutbox",
                columns: new[] { "StationId", "Status", "Priority", "CreatedAtUtc" });

            migrationBuilder.CreateIndex(
                name: "IX_SmsOutbox_StationId_SubscriberId_Status",
                table: "SmsOutbox",
                columns: new[] { "StationId", "SubscriberId", "Status" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "SmsOutbox");

            migrationBuilder.DropIndex(
                name: "IX_Stations_SmsGatewayApiKeyHash",
                table: "Stations");

            migrationBuilder.DropColumn(
                name: "ConsecutiveSmsFailures",
                table: "Stations");

            migrationBuilder.DropColumn(
                name: "IsSmsEnabled",
                table: "Stations");

            migrationBuilder.DropColumn(
                name: "IsSmsGatewayPaused",
                table: "Stations");

            migrationBuilder.DropColumn(
                name: "LastSmsGatewayHeartbeatUtc",
                table: "Stations");

            migrationBuilder.DropColumn(
                name: "SendPhoneChangeAlertToOldNumber",
                table: "Stations");

            migrationBuilder.DropColumn(
                name: "SmsGatewayApiKeyHash",
                table: "Stations");
        }
    }
}
