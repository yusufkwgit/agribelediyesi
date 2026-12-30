using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using System.Text.RegularExpressions;

namespace AgriBelediyesi.Api.Tests;

public static class CitizenClient
{
    private const string Password = "Vatandas-Sifre-1";

    /// <summary>Yeni bir vatandaş hesabı açar ve onun adına istek gönderen istemciyi döndürür.</summary>
    public static async Task<HttpClient> SignInCitizenAsync(this ApiFactory factory)
    {
        var client = factory.NewClient();
        var email = $"{Guid.NewGuid():N}@vatandas.test";
        await client.PostAsJsonAsync("/api/citizen/register",
            new { fullName = "Ali Veli", email, password = Password, privacyNoticeRead = true });
        var code = Regex.Match(factory.Emails.Sent.Last(m => m.To == email).Body, @"\b\d{6}\b").Value;
        var response = await client.PostAsJsonAsync("/api/citizen/confirm-email",
            new { email, code, password = Password });
        response.EnsureSuccessStatusCode();
        var session = await response.Content.ReadFromJsonAsync<JsonElement>();
        client.DefaultRequestHeaders.Authorization =
            new AuthenticationHeaderValue("Bearer", session.GetProperty("accessToken").GetString());
        return client;
    }
}
