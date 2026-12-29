using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace AgriBelediyesi.Api.Data.Migrations
{
    /// <inheritdoc />
    public partial class AddRequestFiles : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "RequestFiles",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    RequestId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    Kind = table.Column<string>(type: "nvarchar(10)", maxLength: 10, nullable: false),
                    FileName = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    SortOrder = table.Column<int>(type: "int", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_RequestFiles", x => x.Id);
                    table.ForeignKey(
                        name: "FK_RequestFiles_Requests_RequestId",
                        column: x => x.RequestId,
                        principalTable: "Requests",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_RequestFiles_RequestId",
                table: "RequestFiles",
                column: "RequestId");

            // Önceki taleplerin fotoğrafı sütun silinmeden taşınır. EXEC, betik olarak
            // çalıştırılınca silinmiş sütun yüzünden derleme hatası olmasın diyedir.
            migrationBuilder.Sql("""
                EXEC(N'INSERT INTO RequestFiles (Id, RequestId, Kind, FileName, SortOrder)
                SELECT NEWID(), Id, N''Photo'', PhotoFile, 0 FROM Requests WHERE PhotoFile IS NOT NULL')
                """);

            migrationBuilder.DropColumn(
                name: "PhotoFile",
                table: "Requests");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            // Eski yapı talep başına tek fotoğraf tutar; diğer dosyaların kaydı kaybolur.
            migrationBuilder.AddColumn<string>(
                name: "PhotoFile",
                table: "Requests",
                type: "nvarchar(50)",
                maxLength: 50,
                nullable: true);

            migrationBuilder.Sql("""
                EXEC(N'UPDATE r SET PhotoFile = (SELECT TOP 1 f.FileName FROM RequestFiles f
                WHERE f.RequestId = r.Id AND f.Kind = N''Photo'' ORDER BY f.SortOrder) FROM Requests r')
                """);

            migrationBuilder.DropTable(
                name: "RequestFiles");
        }
    }
}
