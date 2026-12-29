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
        var file = await Request.ReadFileAsync(ImageStore.MaxUploadBytes, ct);
        if (file is null)
        {
            return Problem("Görsel en fazla 10 MB olabilir.",
                statusCode: StatusCodes.Status413PayloadTooLarge);
        }

        var url = await images.SaveAsync(file);
        return url is null
            ? Problem("Dosya okunamadı. JPEG, PNG veya WebP görsel seçin.",
                statusCode: StatusCodes.Status400BadRequest)
            : new UploadedImage(url);
    }
}
