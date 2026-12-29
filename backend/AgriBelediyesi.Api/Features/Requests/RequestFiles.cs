using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.Images;

namespace AgriBelediyesi.Api.Features.Requests;

/// <summary>Vatandaşın talebe eklediği dosyaları denetleyip özel klasöre yazar.</summary>
public class RequestFiles(ImageStore images)
{
    public const int MaxPhotos = 5;
    public const int MaxVideoBytes = 100 * 1024 * 1024;

    /// <summary>Bütün dosyalar ve formun metinleri.</summary>
    public const int MaxBodyBytes = MaxPhotos * ImageStore.MaxUploadBytes + MaxVideoBytes + 1024 * 1024;

    /// <summary>Hata varsa hiçbir dosya diskte kalmaz.</summary>
    public async Task<(List<RequestFile> Files, string? Error, int StatusCode)> SaveAsync(
        IReadOnlyList<IFormFile> photos, IFormFile? video, CancellationToken ct)
    {
        if (photos.Any(p => p.Length > ImageStore.MaxUploadBytes))
            return ([], "Her fotoğraf en fazla 10 MB olabilir.", StatusCodes.Status413PayloadTooLarge);
        if (video?.Length > MaxVideoBytes)
            return ([], "Video en fazla 100 MB olabilir.", StatusCodes.Status413PayloadTooLarge);
        if (video is not null && !images.HasRoomFor(video.Length))
            return ([], "Şu an video kabul edemiyoruz. Talebinizi videosuz gönderebilirsiniz.",
                StatusCodes.Status503ServiceUnavailable);

        var files = new List<RequestFile>();
        try
        {
            foreach (var photo in photos)
            {
                using var buffer = new MemoryStream((int)photo.Length);
                await photo.CopyToAsync(buffer, ct);
                if (await images.SavePrivateAsync(buffer.ToArray()) is not { } name)
                {
                    Delete(files);
                    return ([], "Fotoğraf okunamadı. JPEG, PNG veya WebP görsel seçin.",
                        StatusCodes.Status400BadRequest);
                }

                files.Add(new RequestFile { Kind = RequestFileKind.Photo, FileName = name, SortOrder = files.Count });
            }

            if (video is not null)
            {
                await using var stream = video.OpenReadStream();
                if (await images.SavePrivateVideoAsync(stream, ct) is not { } name)
                {
                    Delete(files);
                    return ([], "Video okunamadı. MP4, MOV veya WebM video seçin.",
                        StatusCodes.Status400BadRequest);
                }

                files.Add(new RequestFile { Kind = RequestFileKind.Video, FileName = name, SortOrder = files.Count });
            }
        }
        catch
        {
            Delete(files);
            throw;
        }

        return (files, null, StatusCodes.Status200OK);
    }

    /// <summary>Kaydı olmayan kişisel dosya diskte kalmasın.</summary>
    public void Delete(IEnumerable<RequestFile> files)
    {
        foreach (var file in files) images.DeletePrivate(file.FileName);
    }
}
