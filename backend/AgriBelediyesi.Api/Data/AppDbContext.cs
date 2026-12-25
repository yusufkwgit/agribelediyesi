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
    public DbSet<NewsArticle> News => Set<NewsArticle>();
    public DbSet<Event> Events => Set<Event>();
    public DbSet<Tender> Tenders => Set<Tender>();
    public DbSet<Obituary> Obituaries => Set<Obituary>();
    public DbSet<Pharmacy> Pharmacies => Set<Pharmacy>();
    public DbSet<DutyDay> DutyDays => Set<DutyDay>();

    protected override void ConfigureConventions(ModelConfigurationBuilder configuration) =>
        configuration.Properties<DateTime>().HaveConversion<UtcConverter>();

    protected override void OnModelCreating(ModelBuilder builder)
    {
        base.OnModelCreating(builder);

        builder.Entity<AppUser>().Property(u => u.FullName).HasMaxLength(150);

        builder.Entity<RefreshToken>(token =>
        {
            token.Property(t => t.TokenHash).HasMaxLength(64);
            token.Property(t => t.Stamp).HasMaxLength(64);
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

        builder.Entity<NewsArticle>(news =>
        {
            news.Property(n => n.Title).HasMaxLength(200);
            news.Property(n => n.Summary).HasMaxLength(500);
            news.Property(n => n.Category).HasConversion<string>().HasMaxLength(30);
            news.Property(n => n.ImageUrl).HasMaxLength(100);
            news.HasIndex(n => new { n.IsPublished, n.PublishedAt });
        });

        builder.Entity<Event>(item =>
        {
            item.Property(e => e.Title).HasMaxLength(200);
            item.Property(e => e.Venue).HasMaxLength(200);
            item.Property(e => e.Category).HasConversion<string>().HasMaxLength(30);
            item.Property(e => e.ImageUrl).HasMaxLength(100);
            item.HasIndex(e => new { e.IsPublished, e.VisibleUntil });
        });

        builder.Entity<Tender>(tender =>
        {
            tender.Property(t => t.Title).HasMaxLength(200);
            tender.Property(t => t.Summary).HasMaxLength(500);
            tender.Property(t => t.Number).HasMaxLength(100);
            tender.Property(t => t.OfficialUrl).HasMaxLength(1000);
            tender.HasIndex(t => new { t.IsPublished, t.PublishedAt });
        });

        builder.Entity<Obituary>(obituary =>
        {
            obituary.Property(o => o.FullName).HasMaxLength(150);
            obituary.Property(o => o.Neighborhood).HasMaxLength(150);
            obituary.Property(o => o.Status).HasConversion<string>().HasMaxLength(30);
            obituary.Property(o => o.Mosque).HasMaxLength(150);
            obituary.Property(o => o.Cemetery).HasMaxLength(150);
            obituary.Property(o => o.CondolenceAddress).HasMaxLength(300);
            obituary.HasIndex(o => new { o.IsPublished, o.FuneralDate });
        });

        builder.Entity<Pharmacy>(pharmacy =>
        {
            pharmacy.Property(p => p.Name).HasMaxLength(150);
            pharmacy.Property(p => p.District).HasConversion<string>().HasMaxLength(30);
            pharmacy.Property(p => p.Phone).HasMaxLength(20);
            pharmacy.Property(p => p.Address).HasMaxLength(300);
        });

        builder.Entity<DutyDay>(day =>
        {
            day.HasKey(d => d.Date);
            day.HasMany(d => d.Pharmacies).WithMany().UsingEntity("DutyDayPharmacies");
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
