using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.Auth;
using AgriBelediyesi.Api.Features.Requests;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.JsonWebTokens;

namespace AgriBelediyesi.Api.Features.Citizens;

[ApiController]
[Authorize(AppPolicies.Citizen)]
[Route("api/citizen/requests")]
public class CitizenRequestsController(AppDbContext db) : ControllerBase
{
    private const int MaxItems = 100;

    /// <summary>Giriş yapan vatandaşın hesabından gönderdiği talepler, en yeni önce.</summary>
    [HttpGet]
    public async Task<IReadOnlyList<TrackedRequest>> List(CancellationToken ct)
    {
        Response.Headers.CacheControl = "no-store";
        var id = User.FindFirst(JwtRegisteredClaimNames.Sub)!.Value;
        var items = await db.Requests.AsNoTracking().Include(r => r.Files).Where(r => r.CitizenId == id)
            .OrderByDescending(r => r.CreatedAt).Take(MaxItems).ToListAsync(ct);
        return items.Select(r => TrackedRequest.From(r, id)).ToList();
    }
}
