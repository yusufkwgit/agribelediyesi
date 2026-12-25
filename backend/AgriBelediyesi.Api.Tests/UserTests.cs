using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.Auth;
using AgriBelediyesi.Api.Features.Users;

namespace AgriBelediyesi.Api.Tests;

public class UserTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private const string Url = "/api/admin/users";
    private const string NewPassword = "Yeni-Sifre-456";

    private static SaveUserRequest Request(string? email = null, bool active = true, params string[] roles) =>
        new("Ayşe Yılmaz", email ?? $"{Guid.NewGuid():N}@agri.test", roles.Length == 0 ? [AppRoles.Press] : roles, active);

    private static async Task<T> Read<T>(HttpResponseMessage response)
    {
        Assert.True(response.IsSuccessStatusCode, await response.Content.ReadAsStringAsync());
        return (await response.Content.ReadFromJsonAsync<T>())!;
    }

    private async Task<HttpResponseMessage> TryLogin(string email, string password) =>
        await factory.NewClient().PostAsJsonAsync("/api/auth/login", new LoginRequest(email, password));

    private async Task<(HttpClient Client, AuthResponse Auth)> Login(string email, string password)
    {
        var auth = await Read<AuthResponse>(await TryLogin(email, password));
        var client = factory.NewClient();
        Use(client, auth);
        return (client, auth);
    }

    private static void Use(HttpClient client, AuthResponse auth) =>
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", auth.AccessToken);

    private static Task<HttpResponseMessage> ChangePassword(HttpClient client, string current, string next) =>
        client.PostAsJsonAsync("/api/auth/change-password", new ChangePasswordRequest(current, next));

    private async Task<HttpStatusCode> Refresh(AuthResponse auth) => (await factory.NewClient()
        .PostAsJsonAsync("/api/auth/refresh", new RefreshRequest(auth.RefreshToken))).StatusCode;

    /// <summary>Kullanıcıyı oluşturur ve geçici şifresini değiştirir.</summary>
    private async Task<(AdminUser User, HttpClient Client, AuthResponse Auth)> ReadyUser(HttpClient admin)
    {
        var created = await Read<UserWithPassword>(await admin.PostAsJsonAsync(Url, Request()));
        var (client, _) = await Login(created.User.Email, created.TemporaryPassword);
        var auth = await Read<AuthResponse>(await ChangePassword(client, created.TemporaryPassword, NewPassword));
        Use(client, auth);
        return (created.User, client, auth);
    }

    [Fact]
    public async Task New_user_can_only_change_the_temporary_password_first()
    {
        var admin = await factory.SignInAsync(AppRoles.Admin);
        var created = await Read<UserWithPassword>(await admin.PostAsJsonAsync(Url, Request()));
        var (client, auth) = await Login(created.User.Email, created.TemporaryPassword);
        Assert.True(auth.User.MustChangePassword);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.GetAsync("/api/admin/news")).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await client.GetAsync("/api/auth/me")).StatusCode);

        var renewed = await Read<AuthResponse>(await ChangePassword(client, created.TemporaryPassword, NewPassword));
        Assert.False(renewed.User.MustChangePassword);
        Assert.Equal(HttpStatusCode.Unauthorized, (await client.GetAsync("/api/auth/me")).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, await Refresh(auth));

        Use(client, renewed);
        Assert.Equal(HttpStatusCode.OK, (await client.GetAsync("/api/admin/news")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.GetAsync(Url)).StatusCode);
        Assert.Equal(HttpStatusCode.OK, await Refresh(renewed));
    }

    [Fact]
    public async Task Bad_password_changes_are_rejected_and_keep_the_session()
    {
        var admin = await factory.SignInAsync(AppRoles.Admin);
        var created = await Read<UserWithPassword>(await admin.PostAsJsonAsync(Url, Request()));
        var (client, _) = await Login(created.User.Email, created.TemporaryPassword);
        (string Current, string Next)[] bad =
        [
            ("yanlis", NewPassword), (created.TemporaryPassword, "kisa"),
            (created.TemporaryPassword, created.TemporaryPassword),
        ];
        foreach (var (current, next) in bad)
            Assert.Equal(HttpStatusCode.BadRequest, (await ChangePassword(client, current, next)).StatusCode);
        var me = await Read<UserResponse>(await client.GetAsync("/api/auth/me"));
        Assert.True(me.MustChangePassword);
    }

    [Fact]
    public async Task Role_change_and_deactivation_end_sessions_immediately()
    {
        var admin = await factory.SignInAsync(AppRoles.Admin);
        var (user, client, auth) = await ReadyUser(admin);
        Assert.Equal(HttpStatusCode.OK, (await client.GetAsync("/api/admin/news")).StatusCode);

        await Read<AdminUser>(await admin.PutAsJsonAsync($"{Url}/{user.Id}",
            Request(user.Email, true, AppRoles.WhiteDesk)));
        Assert.Equal(HttpStatusCode.Unauthorized, (await client.GetAsync("/api/admin/news")).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, await Refresh(auth));
        var (again, _) = await Login(user.Email, NewPassword);
        Assert.Equal(HttpStatusCode.Forbidden, (await again.GetAsync("/api/admin/news")).StatusCode);

        await Read<AdminUser>(await admin.PutAsJsonAsync($"{Url}/{user.Id}",
            Request(user.Email, false, AppRoles.WhiteDesk)));
        Assert.Equal(HttpStatusCode.Unauthorized, (await again.GetAsync("/api/auth/me")).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await TryLogin(user.Email, NewPassword)).StatusCode);
    }

    [Fact]
    public async Task Renaming_keeps_the_session()
    {
        var admin = await factory.SignInAsync(AppRoles.Admin);
        var (user, client, _) = await ReadyUser(admin);
        var newEmail = $"{Guid.NewGuid():N}@agri.test";
        await Read<AdminUser>(await admin.PutAsJsonAsync($"{Url}/{user.Id}", Request(newEmail)));
        Assert.Equal(newEmail, (await Read<UserResponse>(await client.GetAsync("/api/auth/me"))).Email);
        await Login(newEmail, NewPassword);
    }

    [Fact]
    public async Task Reset_unlocks_and_replaces_the_password()
    {
        var admin = await factory.SignInAsync(AppRoles.Admin);
        var (user, client, _) = await ReadyUser(admin);
        for (var i = 0; i < 5; i++) await TryLogin(user.Email, "yanlis");
        Assert.Equal(HttpStatusCode.Unauthorized, (await TryLogin(user.Email, NewPassword)).StatusCode);

        var reset = await Read<UserWithPassword>(await admin.PostAsync($"{Url}/{user.Id}/reset-password", null));
        Assert.Equal(HttpStatusCode.Unauthorized, (await client.GetAsync("/api/auth/me")).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await TryLogin(user.Email, NewPassword)).StatusCode);
        Assert.True((await Login(user.Email, reset.TemporaryPassword)).Auth.User.MustChangePassword);
    }

    [Fact]
    public async Task Admin_cannot_lock_themselves_out()
    {
        var admin = await factory.SignInAsync(AppRoles.Admin);
        var me = await Read<UserResponse>(await admin.GetAsync("/api/auth/me"));
        SaveUserRequest[] attempts =
            [Request(me.Email, true, AppRoles.Press), Request(me.Email, false, AppRoles.Admin)];
        foreach (var attempt in attempts)
            Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"{Url}/{me.Id}", attempt)).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest,
            (await admin.PostAsync($"{Url}/{me.Id}/reset-password", null)).StatusCode);

        var renamed = await Read<AdminUser>(
            await admin.PutAsJsonAsync($"{Url}/{me.Id}", Request(me.Email, true, AppRoles.Admin)));
        Assert.Equal("Ayşe Yılmaz", renamed.FullName);
    }

    [Fact]
    public async Task Invalid_users_are_rejected_in_turkish()
    {
        var admin = await factory.SignInAsync(AppRoles.Admin);
        var existing = await Read<UserWithPassword>(await admin.PostAsJsonAsync(Url, Request()));
        var duplicate = await admin.PostAsJsonAsync(Url, Request(existing.User.Email.ToUpperInvariant()));
        Assert.Equal(HttpStatusCode.BadRequest, duplicate.StatusCode);
        var errors = (await duplicate.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("errors");
        Assert.Equal("Bu e-posta başka bir kullanıcıda kayıtlı.",
            Assert.Single(errors.EnumerateObject().SelectMany(e => e.Value.EnumerateArray())).GetString());

        object[] invalid =
        [
            Request("eposta-degil"), Request(null, true, "Patron"),
            new { fullName = "Ad", email = "a@agri.test", roles = Array.Empty<string>() },
            new { fullName = "Ad", email = "a@agri.test" },
        ];
        foreach (var body in invalid)
            Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync(Url, body)).StatusCode);
    }

    [Fact]
    public async Task Only_admin_can_manage_users()
    {
        foreach (var role in new[] { AppRoles.Press, AppRoles.WhiteDesk })
        {
            var client = await factory.SignInAsync(role);
            Assert.Equal(HttpStatusCode.Forbidden, (await client.GetAsync(Url)).StatusCode);
            Assert.Equal(HttpStatusCode.Forbidden,
                (await client.PostAsJsonAsync(Url, Request(null, true, AppRoles.Admin))).StatusCode);
        }

        Assert.Equal(HttpStatusCode.Unauthorized, (await factory.NewClient().GetAsync(Url)).StatusCode);
    }
}
