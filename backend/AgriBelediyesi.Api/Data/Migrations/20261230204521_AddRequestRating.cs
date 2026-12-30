using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace AgriBelediyesi.Api.Data.Migrations
{
    /// <inheritdoc />
    public partial class AddRequestRating : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<int>(
                name: "Rating",
                table: "Requests",
                type: "int",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "Rating",
                table: "Requests");
        }
    }
}
