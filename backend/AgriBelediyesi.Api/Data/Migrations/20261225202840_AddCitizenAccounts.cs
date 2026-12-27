using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace AgriBelediyesi.Api.Data.Migrations
{
    /// <inheritdoc />
    public partial class AddCitizenAccounts : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "CitizenId",
                table: "Requests",
                type: "nvarchar(450)",
                nullable: true);

            migrationBuilder.AddColumn<bool>(
                name: "IsCitizen",
                table: "AspNetUsers",
                type: "bit",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<DateTime>(
                name: "PrivacyNoticeReadAt",
                table: "AspNetUsers",
                type: "datetime2",
                nullable: true);

            migrationBuilder.CreateTable(
                name: "AccountCodes",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    UserId = table.Column<string>(type: "nvarchar(450)", nullable: false),
                    Purpose = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    CodeHash = table.Column<string>(type: "nvarchar(200)", maxLength: 200, nullable: false),
                    CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false),
                    ExpiresAt = table.Column<DateTime>(type: "datetime2", nullable: false),
                    UsedAt = table.Column<DateTime>(type: "datetime2", nullable: true),
                    Attempts = table.Column<int>(type: "int", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_AccountCodes", x => x.Id);
                    table.ForeignKey(
                        name: "FK_AccountCodes_AspNetUsers_UserId",
                        column: x => x.UserId,
                        principalTable: "AspNetUsers",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_Requests_CitizenId",
                table: "Requests",
                column: "CitizenId");

            migrationBuilder.CreateIndex(
                name: "IX_AccountCodes_UserId",
                table: "AccountCodes",
                column: "UserId");

            migrationBuilder.AddForeignKey(
                name: "FK_Requests_AspNetUsers_CitizenId",
                table: "Requests",
                column: "CitizenId",
                principalTable: "AspNetUsers",
                principalColumn: "Id",
                onDelete: ReferentialAction.SetNull);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_Requests_AspNetUsers_CitizenId",
                table: "Requests");

            migrationBuilder.DropTable(
                name: "AccountCodes");

            migrationBuilder.DropIndex(
                name: "IX_Requests_CitizenId",
                table: "Requests");

            migrationBuilder.DropColumn(
                name: "CitizenId",
                table: "Requests");

            migrationBuilder.DropColumn(
                name: "IsCitizen",
                table: "AspNetUsers");

            migrationBuilder.DropColumn(
                name: "PrivacyNoticeReadAt",
                table: "AspNetUsers");
        }
    }
}
