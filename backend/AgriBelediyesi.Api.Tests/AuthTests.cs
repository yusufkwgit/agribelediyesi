using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.Auth;
using Microsoft.EntityFrameworkCore;

namespace AgriBelediyesi.Api.Tests;

public class AuthTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private readonly HttpClient _client = factory.NewClient();

    private Task<HttpResponseMessage> Login(string email, string password = ApiFactory.Password, bool cookie = false) =>
        _client.PostAsJsonAsync("/api/auth/login", new LoginRequest(email, password, cookie));

    private Task<HttpResponseMessage> Refresh(string? token) =>
        _client.PostAsJsonAsync("/api/auth/refresh", new RefreshRequest(token));

    private static async Task<AuthResponse> Read(HttpResponseMessage response)
    {
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        return (await response.Content.ReadFromJsonAsync<AuthResponse>())!;
    }

    [Fact]
    public async Task Admin_logs_in_and_reads_own_profile()
    {
        var auth = await Read(await Login(ApiFactory.AdminEmail));
        Assert.Equal([AppRoles.Admin], auth.User.Roles);

        var request = new HttpRequestMessage(HttpMethod.Get, "/api/auth/me");
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", auth.AccessToken);
        var me = await (await _client.SendAsync(request)).Content.ReadFromJsonAsync<UserResponse>();
        Assert.Equal(ApiFactory.AdminEmail, me!.Email);
    }

    [Fact]
    public async Task Me_requires_a_valid_token()
    {
        Assert.Equal(HttpStatusCode.Unauthorized, (await _client.GetAsync("/api/auth/me")).StatusCode);

        var auth = await Read(await Login(ApiFactory.AdminEmail));
        var parts = auth.AccessToken.Split('.');
        var request = new HttpRequestMessage(HttpMethod.Get, "/api/auth/me");
        request.Headers.Authorization =
            new AuthenticationHeaderValue("Bearer", $"{parts[0]}.{parts[1]}.{new string('A', parts[2].Length)}");
        Assert.Equal(HttpStatusCode.Unauthorized, (await _client.SendAsync(request)).StatusCode);
    }

    [Fact]
    public async Task Wrong_password_unknown_and_inactive_users_are_rejected()
    {
        var inactive = await factory.CreateUserAsync(isActive: false);
        Assert.Equal(HttpStatusCode.Unauthorized, (await Login(ApiFactory.AdminEmail, "yanlis")).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await Login("yok@agri.test")).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await Login(inactive)).StatusCode);
    }

    [Fact]
    public async Task Account_locks_after_five_failures()
    {
        var email = await factory.CreateUserAsync();
        for (var i = 0; i < 5; i++) await Login(email, "yanlis");
        Assert.Equal(HttpStatusCode.Unauthorized, (await Login(email)).StatusCode);
    }

    [Fact]
    public async Task Reusing_a_rotated_token_closes_only_that_session()
    {
        var email = await factory.CreateUserAsync();
        var other = await Read(await Login(email));
        var first = await Read(await Login(email));
        var second = await Read(await Refresh(first.RefreshToken));
        Assert.NotEqual(first.RefreshToken, second.RefreshToken);

        Assert.Equal(HttpStatusCode.Unauthorized, (await Refresh(first.RefreshToken)).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await Refresh(second.RefreshToken)).StatusCode);
        await Read(await Refresh(other.RefreshToken));
    }

    [Fact]
    public async Task Concurrent_refreshes_succeed_at_most_once()
    {
        var auth = await Read(await Login(await factory.CreateUserAsync()));
        var responses = await Task.WhenAll(Enumerable.Range(0, 5).Select(_ => Refresh(auth.RefreshToken)));
        Assert.Single(responses, r => r.StatusCode == HttpStatusCode.OK);
        Assert.Equal(4, responses.Count(r => r.StatusCode == HttpStatusCode.Unauthorized));
    }

    [Fact]
    public async Task Expired_token_and_deactivated_user_cannot_refresh()
    {
        var expired = await Read(await Login(await factory.CreateUserAsync()));
        var deactivated = await Read(await Login(await factory.CreateUserAsync()));
        await factory.WithDbAsync(async db =>
        {
            await db.RefreshTokens.Where(t => t.UserId == expired.User.Id)
                .ExecuteUpdateAsync(s => s.SetProperty(t => t.ExpiresAt, DateTime.UtcNow.AddMinutes(-1)));
            await db.Users.Where(u => u.Id == deactivated.User.Id)
                .ExecuteUpdateAsync(s => s.SetProperty(u => u.IsActive, false));
        });

        Assert.Equal(HttpStatusCode.Unauthorized, (await Refresh(expired.RefreshToken)).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await Refresh(deactivated.RefreshToken)).StatusCode);
    }

    [Fact]
    public async Task Logout_ends_the_session()
    {
        var auth = await Read(await Login(await factory.CreateUserAsync()));
        var logout = await _client.PostAsJsonAsync("/api/auth/logout", new RefreshRequest(auth.RefreshToken));
        Assert.Equal(HttpStatusCode.NoContent, logout.StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await Refresh(auth.RefreshToken)).StatusCode);
    }

    [Fact]
    public async Task Web_login_keeps_refresh_token_in_http_only_cookie()
    {
        var response = await Login(await factory.CreateUserAsync(), cookie: true);
        Assert.Null((await Read(response)).RefreshToken);

        var cookie = Assert.Single(response.Headers.GetValues("Set-Cookie"));
        Assert.Contains("httponly", cookie);
        Assert.Contains("secure", cookie);
        Assert.Contains("samesite=strict", cookie);

        var request = new HttpRequestMessage(HttpMethod.Post, "/api/auth/refresh")
        {
            Content = JsonContent.Create(new RefreshRequest()),
        };
        request.Headers.Add("Cookie", cookie.Split(';')[0]);
        var refreshed = await _client.SendAsync(request);
        Assert.Null((await Read(refreshed)).RefreshToken);
        Assert.Single(refreshed.Headers.GetValues("Set-Cookie"));
    }
}

public class LoginRateLimitTests(StrictLoginFactory factory) : IClassFixture<StrictLoginFactory>
{
    [Fact]
    public async Task Too_many_logins_are_throttled()
    {
        var client = factory.NewClient();
        var request = new LoginRequest("yok@agri.test", "yanlis");
        for (var i = 0; i < 2; i++)
            Assert.Equal(HttpStatusCode.Unauthorized, (await client.PostAsJsonAsync("/api/auth/login", request)).StatusCode);
        Assert.Equal(HttpStatusCode.TooManyRequests, (await client.PostAsJsonAsync("/api/auth/login", request)).StatusCode);
    }
}
