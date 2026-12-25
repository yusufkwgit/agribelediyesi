using AgriBelediyesi.Api.Data;
using Microsoft.AspNetCore.Mvc.ModelBinding;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Features.Images;

/// <summary>
/// İçerik kayıtlarının görsellerini denetler. Görseli olan her yeni kayıt türü
/// <see cref="DeleteIfUnusedAsync"/> içine eklenmelidir.
/// </summary>
public class ContentImages(AppDbContext db, ImageStore store)
{
    public bool Validate(string? url, ModelStateDictionary modelState)
    {
        if (url is null || store.Exists(url)) return true;
        modelState.AddModelError("ImageUrl", "Görsel bulunamadı. Yeniden yükleyin.");
        return false;
    }

    /// <summary>Değişiklik kaydedildikten sonra çağrılır.</summary>
    public async Task DeleteIfUnusedAsync(string? url)
    {
        if (url is null ||
            await db.News.AnyAsync(n => n.ImageUrl == url) ||
            await db.Events.AnyAsync(e => e.ImageUrl == url)) return;
        store.Delete(url);
    }
}
