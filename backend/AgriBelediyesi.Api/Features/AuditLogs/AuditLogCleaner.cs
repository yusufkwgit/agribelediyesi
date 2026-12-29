using System.ComponentModel.DataAnnotations;
using AgriBelediyesi.Api.Data;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace AgriBelediyesi.Api.Features.AuditLogs;

public class AuditLogOptions
{
    public const string Section = "AuditLogs";

    /// <summary>Bundan eski kayıtlar silinir. Sıfır yazılıp bütün kayıtlar silinmesin diye en az 1'dir.</summary>
    [Range(1, 1200)]
    public int RetentionMonths { get; set; } = 24;
}

/// <summary>Saklama süresi dolan işlem kayıtlarını açılışta ve günde bir kez siler.</summary>
public class AuditLogCleaner(
    IServiceScopeFactory scopes, IOptions<AuditLogOptions> options, TimeProvider clock,
    ILogger<AuditLogCleaner> logger) : BackgroundService
{
    private static readonly TimeSpan Interval = TimeSpan.FromDays(1);

    /// <summary>Parça parça silinir ki panel bu sırada kayıt yazarken beklemesin.</summary>
    private const int BatchSize = 2000;

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        using var timer = new PeriodicTimer(Interval, clock);
        do
        {
            try
            {
                await CleanAsync(stoppingToken);
            }
            catch (Exception error) when (error is not OperationCanceledException)
            {
                // Veritabanına ulaşılamaması API'yi durdurmasın; ertesi gün yeniden denenir.
                logger.LogError(error, "Eski işlem kayıtları silinemedi.");
            }
        } while (await timer.WaitForNextTickAsync(stoppingToken));
    }

    /// <returns>Silinen kayıt sayısı.</returns>
    public async Task<int> CleanAsync(CancellationToken ct = default)
    {
        await using var scope = scopes.CreateAsyncScope();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        var oldest = clock.GetUtcNow().UtcDateTime.AddMonths(-options.Value.RetentionMonths);
        var total = 0;
        int deleted;
        do
        {
            deleted = await db.AuditLogs.Where(a => a.CreatedAt < oldest)
                .OrderBy(a => a.CreatedAt).Take(BatchSize).ExecuteDeleteAsync(ct);
            total += deleted;
        } while (deleted == BatchSize);

        if (total > 0) logger.LogInformation("Saklama süresi dolan {Count} işlem kaydı silindi.", total);
        return total;
    }
}
