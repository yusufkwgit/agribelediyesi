using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc.ModelBinding;

namespace AgriBelediyesi.Api.Features.Auth;

public static class IdentityErrorExtensions
{
    public static void AddIdentityErrors(this ModelStateDictionary modelState, IdentityResult result)
    {
        foreach (var message in result.Errors.Select(e => e.Description).Distinct())
            modelState.AddModelError("", message);
    }
}
