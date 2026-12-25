using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace AgriBelediyesi.Api.Data.Migrations
{
    /// <inheritdoc />
    public partial class AddPharmacies : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "DutyDays",
                columns: table => new
                {
                    Date = table.Column<DateOnly>(type: "date", nullable: false),
                    StartsAt = table.Column<TimeOnly>(type: "time", nullable: false),
                    EndsAt = table.Column<TimeOnly>(type: "time", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_DutyDays", x => x.Date);
                });

            migrationBuilder.CreateTable(
                name: "Pharmacies",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    Name = table.Column<string>(type: "nvarchar(150)", maxLength: 150, nullable: false),
                    District = table.Column<string>(type: "nvarchar(30)", maxLength: 30, nullable: false),
                    Phone = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    Address = table.Column<string>(type: "nvarchar(300)", maxLength: 300, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Pharmacies", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "DutyDayPharmacies",
                columns: table => new
                {
                    DutyDayDate = table.Column<DateOnly>(type: "date", nullable: false),
                    PharmaciesId = table.Column<Guid>(type: "uniqueidentifier", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_DutyDayPharmacies", x => new { x.DutyDayDate, x.PharmaciesId });
                    table.ForeignKey(
                        name: "FK_DutyDayPharmacies_DutyDays_DutyDayDate",
                        column: x => x.DutyDayDate,
                        principalTable: "DutyDays",
                        principalColumn: "Date",
                        onDelete: ReferentialAction.Cascade);
                    table.ForeignKey(
                        name: "FK_DutyDayPharmacies_Pharmacies_PharmaciesId",
                        column: x => x.PharmaciesId,
                        principalTable: "Pharmacies",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_DutyDayPharmacies_PharmaciesId",
                table: "DutyDayPharmacies",
                column: "PharmaciesId");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "DutyDayPharmacies");

            migrationBuilder.DropTable(
                name: "DutyDays");

            migrationBuilder.DropTable(
                name: "Pharmacies");
        }
    }
}
