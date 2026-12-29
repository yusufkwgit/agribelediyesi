using AgriBelediyesi.Api.Data;
using Microsoft.AspNetCore.Authorization;

namespace AgriBelediyesi.Api.Features.Auth;

/// <summary>
/// Yetki kuralları. <see cref="SignedIn"/> dışındakiler, geçici şifresini henüz
/// değiştirmemiş kullanıcıları da reddeder. Bu yüzden uçlarda
/// <c>[Authorize(Roles = …)]</c> yerine bu kurallar kullanılmalıdır.
/// </summary>
public static class AppPolicies
{
    /// <summary>Vatandaş hesabı. Diğer bütün kurallar vatandaşı reddeder.</summary>
    public const string Citizen = "Citizen";

    /// <summary>Personelin şifre değiştirmesi ve kendi profilini okuması için.</summary>
    public const string SignedIn = "SignedIn";

    public const string ManageContent = "ManageContent";
    public const string ManageUsers = "ManageUsers";
    public const string ViewAuditLogs = "ViewAuditLogs";

    /// <summary>Vatandaş talepleri; kişisel veri içerdiğinden basına kapalıdır.</summary>
    public const string ManageRequests = "ManageRequests";

    public static IServiceCollection AddAppPolicies(this IServiceCollection services)
    {
        services.AddAuthorizationBuilder()
            .AddPolicy(SignedIn, policy => Staff(policy))
            .AddPolicy(Citizen, policy => policy.RequireClaim(AppClaims.Citizen))
            .AddPolicy(ManageContent, policy => Ready(policy).RequireRole(AppRoles.Admin, AppRoles.Press))
            .AddPolicy(ManageUsers, policy => Ready(policy).RequireRole(AppRoles.Admin))
            .AddPolicy(ViewAuditLogs, policy => Ready(policy).RequireRole(AppRoles.Admin))
            .AddPolicy(ManageRequests, policy => Ready(policy).RequireRole(AppRoles.Admin, AppRoles.WhiteDesk))
            .SetDefaultPolicy(Ready(new AuthorizationPolicyBuilder()).Build())
            // Açıkça [AllowAnonymous] denmeyen her uç giriş ister.
            .SetFallbackPolicy(Ready(new AuthorizationPolicyBuilder()).Build());
        return services;
    }

    private static AuthorizationPolicyBuilder Ready(AuthorizationPolicyBuilder policy) => Staff(policy)
        .RequireAssertion(context => !context.User.HasClaim(c => c.Type == AppClaims.MustChangePassword));

    private static AuthorizationPolicyBuilder Staff(AuthorizationPolicyBuilder policy) => policy
        .RequireAuthenticatedUser()
        .RequireAssertion(context => !context.User.HasClaim(c => c.Type == AppClaims.Citizen));
}

public static class AppClaims
{
    public const string MustChangePassword = "pwd_change";
    public const string Citizen = "citizen";

    /// <summary>Kullanıcının güvenlik damgasının özeti; bkz. <see cref="SessionStamp"/>.</summary>
    public const string Stamp = "stamp";
}
