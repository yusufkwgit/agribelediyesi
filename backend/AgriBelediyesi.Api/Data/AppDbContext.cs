using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Storage.ValueConversion;

namespace AgriBelediyesi.Api.Data;

public class AppDbContext(DbContextOptions<AppDbContext> options)
    : IdentityDbContext<AppUser>(options)
{
    public DbSet<RefreshToken> RefreshTokens => Set<RefreshToken>();
    public DbSet<AccountCode> AccountCodes => Set<AccountCode>();
    public DbSet<Announcement> Announcements => Set<Announcement>();
    public DbSet<NewsArticle> News => Set<NewsArticle>();
    public DbSet<Event> Events => Set<Event>();
    public DbSet<Tender> Tenders => Set<Tender>();
    public DbSet<Obituary> Obituaries => Set<Obituary>();
    public DbSet<Pharmacy> Pharmacies => Set<Pharmacy>();
    public DbSet<DutyDay> DutyDays => Set<DutyDay>();
    public DbSet<CitizenRequest> Requests => Set<CitizenRequest>();
    public DbSet<BusRoute> BusRoutes => Set<BusRoute>();
    public DbSet<ApplicationGuide> ApplicationGuides => Set<ApplicationGuide>();
    public DbSet<RoadStatus> RoadStatuses => Set<RoadStatus>();
    public DbSet<NeighborhoodNotice> NeighborhoodNotices => Set<NeighborhoodNotice>();
    public DbSet<AuditLog> AuditLogs => Set<AuditLog>();
    public DbSet<Notification> Notifications => Set<Notification>();
    public DbSet<NotificationRead> NotificationReads => Set<NotificationRead>();
    public DbSet<NotificationPreference> NotificationPreferences => Set<NotificationPreference>();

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

        builder.Entity<AccountCode>(code =>
        {
            code.Property(c => c.Purpose).HasConversion<string>().HasMaxLength(20);
            code.Property(c => c.CodeHash).HasMaxLength(200);
            code.HasOne<AppUser>().WithMany().HasForeignKey(c => c.UserId);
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

        builder.Entity<CitizenRequest>(request =>
        {
            request.Property(r => r.TrackingCode).HasMaxLength(20);
            request.Property(r => r.Category).HasConversion<string>().HasMaxLength(30);
            request.Property(r => r.Description).HasMaxLength(1000);
            request.Property(r => r.Neighborhood).HasMaxLength(150);
            request.Property(r => r.LocationNote).HasMaxLength(300);
            request.Property(r => r.FullName).HasMaxLength(150);
            request.Property(r => r.Phone).HasMaxLength(20);
            request.Property(r => r.Status).HasConversion<string>().HasMaxLength(30);
            request.Property(r => r.Reply).HasMaxLength(2000);
            request.HasIndex(r => r.TrackingCode).IsUnique();
            request.HasIndex(r => new { r.Status, r.CreatedAt });
            request.HasOne<AppUser>().WithMany().HasForeignKey(r => r.CitizenId).OnDelete(DeleteBehavior.SetNull);
            request.HasMany(r => r.Files).WithOne().HasForeignKey(f => f.RequestId);
        });

        builder.Entity<RequestFile>(file =>
        {
            file.ToTable("RequestFiles");
            file.Property(f => f.Kind).HasConversion<string>().HasMaxLength(10);
            file.Property(f => f.FileName).HasMaxLength(50);
        });

        builder.Entity<BusRoute>(route =>
        {
            route.Property(r => r.Code).HasMaxLength(20);
            route.Property(r => r.Name).HasMaxLength(150);
            route.Property(r => r.StartPoint).HasMaxLength(150);
            route.Property(r => r.EndPoint).HasMaxLength(150);
            route.Property(r => r.Description).HasMaxLength(1000);
            route.HasIndex(r => r.Code).IsUnique();
            route.HasMany(r => r.Stops).WithOne().HasForeignKey(s => s.BusRouteId);
            route.HasMany(r => r.Schedules).WithOne().HasForeignKey(s => s.BusRouteId);
        });

        builder.Entity<BusStop>(stop =>
        {
            stop.ToTable("BusStops");
            stop.Property(s => s.Name).HasMaxLength(150);
            stop.Property(s => s.Direction).HasConversion<string>().HasMaxLength(10);
        });

        builder.Entity<BusSchedule>(schedule =>
        {
            schedule.ToTable("BusSchedules");
            schedule.HasKey(s => new { s.BusRouteId, s.Direction, s.DayType, s.DepartsAt });
            schedule.Property(s => s.Direction).HasConversion<string>().HasMaxLength(10);
            schedule.Property(s => s.DayType).HasConversion<string>().HasMaxLength(10);
            schedule.Property(s => s.DepartsAt).HasPrecision(0);
        });

        builder.Entity<ApplicationGuide>(guide =>
        {
            guide.Property(g => g.Title).HasMaxLength(150);
            guide.Property(g => g.Summary).HasMaxLength(300);
            guide.Property(g => g.Phone).HasMaxLength(20);
            guide.Property(g => g.OnlineUrl).HasMaxLength(1000);
            guide.HasMany(g => g.Sections).WithOne().HasForeignKey(s => s.ApplicationGuideId);
        });

        builder.Entity<ApplicationGuideSection>(section =>
        {
            section.ToTable("ApplicationGuideSections");
            section.Property(s => s.Title).HasMaxLength(200);
        });

        builder.Entity<RoadStatus>(road =>
        {
            road.HasKey(r => r.Neighborhood);
            road.Property(r => r.Neighborhood).HasMaxLength(150);
            road.Property(r => r.State).HasConversion<string>().HasMaxLength(20);
            road.Property(r => r.Note).HasMaxLength(200);
        });

        builder.Entity<NeighborhoodNotice>(notice =>
        {
            notice.Property(n => n.Kind).HasConversion<string>().HasMaxLength(20);
            notice.Property(n => n.Message).HasMaxLength(300);
            notice.Ignore(n => n.VisibleUntil);
            notice.HasIndex(n => n.EndsAt);
        });

        // Kullanıcıya yabancı anahtar yoktur; kayıt, kullanıcı ve içerikten bağımsız kalır.
        builder.Entity<AuditLog>(log =>
        {
            log.Property(a => a.UserId).HasMaxLength(50);
            log.Property(a => a.UserName).HasMaxLength(150);
            log.Property(a => a.Module).HasConversion<string>().HasMaxLength(30);
            log.Property(a => a.Action).HasConversion<string>().HasMaxLength(30);
            log.Property(a => a.TargetId).HasMaxLength(50);
            log.Property(a => a.TargetName).HasMaxLength(200);
            log.Property(a => a.Detail).HasMaxLength(500);
            log.HasIndex(a => a.CreatedAt);
            log.HasIndex(a => new { a.UserId, a.CreatedAt });
            log.HasIndex(a => new { a.Module, a.CreatedAt });
        });

        // Hesap silinince vatandaşın bildirimleri, okundu bilgisi ve tercihleri de silinir.
        builder.Entity<Notification>(notification =>
        {
            notification.Property(n => n.Title).HasMaxLength(200);
            notification.Property(n => n.Message).HasMaxLength(500);
            notification.Property(n => n.Category).HasConversion<string>().HasMaxLength(30);
            notification.Property(n => n.Target).HasConversion<string>().HasMaxLength(30);
            notification.Property(n => n.Url).HasMaxLength(1000);
            notification.Property(n => n.SentBy).HasMaxLength(150);
            notification.HasIndex(n => n.CreatedAt);
            notification.HasOne<AppUser>().WithMany().HasForeignKey(n => n.UserId).OnDelete(DeleteBehavior.Cascade);
        });

        builder.Entity<NotificationRead>(read =>
        {
            read.HasKey(r => new { r.UserId, r.NotificationId });
            read.HasOne<AppUser>().WithMany().HasForeignKey(r => r.UserId);
            // SQL Server aynı tabloya iki yoldan zincirleme silmeye izin vermez.
            read.HasOne<Notification>().WithMany().HasForeignKey(r => r.NotificationId)
                .OnDelete(DeleteBehavior.NoAction);
        });

        builder.Entity<NotificationPreference>(preference =>
        {
            preference.HasKey(p => p.UserId);
            preference.HasOne<AppUser>().WithOne().HasForeignKey<NotificationPreference>(p => p.UserId);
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
