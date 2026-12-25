using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace AgriBelediyesi.Api.Data.Migrations
{
    /// <inheritdoc />
    public partial class AddObituaries : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "Obituaries",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    FullName = table.Column<string>(type: "nvarchar(150)", maxLength: 150, nullable: false),
                    Age = table.Column<int>(type: "int", nullable: true),
                    Neighborhood = table.Column<string>(type: "nvarchar(150)", maxLength: 150, nullable: false),
                    FuneralDate = table.Column<DateOnly>(type: "date", nullable: false),
                    Status = table.Column<string>(type: "nvarchar(30)", maxLength: 30, nullable: false),
                    Mosque = table.Column<string>(type: "nvarchar(150)", maxLength: 150, nullable: false),
                    Cemetery = table.Column<string>(type: "nvarchar(150)", maxLength: 150, nullable: false),
                    CondolenceAddress = table.Column<string>(type: "nvarchar(300)", maxLength: 300, nullable: true),
                    IsPublished = table.Column<bool>(type: "bit", nullable: false),
                    CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false),
                    UpdatedAt = table.Column<DateTime>(type: "datetime2", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Obituaries", x => x.Id);
                });

            migrationBuilder.CreateIndex(
                name: "IX_Obituaries_IsPublished_FuneralDate",
                table: "Obituaries",
                columns: new[] { "IsPublished", "FuneralDate" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "Obituaries");
        }
    }
}
