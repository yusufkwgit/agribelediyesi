using AgriBelediyesi.Api.Features.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace AgriBelediyesi.Api.Features.Images;

public record UploadedImage(string ImageUrl);

[ApiController]
[Authorize(AppPolicies.ManageContent)]
[Route("api/admin/images")]
public class AdminImagesController(ImageStore images) : ControllerBase
{
    /// <summary>Görselin baytları doğrudan istek gövdesinde gönderilir.</summary>
    [HttpPost]
    [Consumes("application/octet-stream")]
    public async Task<ActionResult<UploadedImage>> Upload(CancellationToken ct)
    {
        using var buffer = new MemoryStream();
        var chunk = new byte[81920];
        int read;
        while ((read = await Request.Body.ReadAsync(chunk, ct)) > 0)
        {
            if (buffer.Length + read > ImageStore.MaxUploadBytes)
            {
                return Problem("Görsel en fazla 10 MB olabilir.",
                    statusCode: StatusCodes.Status413PayloadTooLarge);
            }

            buffer.Write(chunk, 0, read);
        }

        var url = await images.SaveAsync(buffer.ToArray());
        return url is null
            ? Problem("Dosya okunamadı. JPEG, PNG veya WebP görsel seçin.",
                statusCode: StatusCodes.Status400BadRequest)
            : new UploadedImage(url);
    }
}
