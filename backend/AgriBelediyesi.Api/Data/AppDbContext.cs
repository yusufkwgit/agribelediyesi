using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Storage.ValueConversion;

namespace AgriBelediyesi.Api.Data;

public class AppDbContext(DbContextOptions<AppDbContext> options)
    : IdentityDbContext<AppUser>(options)
{
    public DbSet<RefreshToken> RefreshTokens => Set<RefreshToken>();
    public DbSet<Announcement> Announcements => Set<Announcement>();

    protected override void ConfigureConventions(ModelConfigurationBuilder configuration) =>
        configuration.Properties<DateTime>().HaveConversion<UtcConverter>();

    protected override void OnModelCreating(ModelBuilder builder)
    {
        base.OnModelCreating(builder);

        builder.Entity<AppUser>().Property(u => u.FullName).HasMaxLength(150);

        builder.Entity<RefreshToken>(token =>
        {
            token.Property(t => t.TokenHash).HasMaxLength(64);
            token.HasIndex(t => t.TokenHash).IsUnique();
            token.HasIndex(t => t.SessionId);
            token.HasOne(t => t.User).WithMany().HasForeignKey(t => t.UserId);
        });

        builder.Entity<Announcement>(announcement =>
        {
            announcement.Property(a => a.Title).HasMaxLength(200);
            announcement.Property(a => a.Summary).HasMaxLength(500);
            announcement.Property(a => a.Category).HasConversion<string>().HasMaxLength(30);
            announcement.HasIndex(a => new { a.IsPublished, a.PublishedAt });
        });

        // Kimlikler sabit olmalı; aksi halde her migration rolleri değiştirir.
        builder.Entity<IdentityRole>().HasData(
            Role("5a4b2f0e-0c51-4c0e-9f0b-1d6a6f1c0001", AppRoles.Admin),
            Role("5a4b2f0e-0c51-4c0e-9f0b-1d6a6f1c0002", AppRoles.Press),
            Role("5a4b2f0e-0c51-4c0e-9f0b-1d6a6f1c0003", AppRoles.WhiteDesk));
    }

    private static IdentityRole Role(string id, string name) => new()
    {
        Id = id,
        Name = name,
        NormalizedName = name.ToUpperInvariant(),
        ConcurrencyStamp = id,
    };

    /// <summary>
    /// SQL Server saat dilimini saklamaz. Okunan değer UTC işaretlenir ki JSON'da
    /// sonuna "Z" gelsin ve istemciler doğru yerel saati göstersin.
    /// </summary>
    private sealed class UtcConverter() : ValueConverter<DateTime, DateTime>(
        value => value,
        value => DateTime.SpecifyKind(value, DateTimeKind.Utc));
}
