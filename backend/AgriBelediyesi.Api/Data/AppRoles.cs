namespace AgriBelediyesi.Api.Data;

public static class AppRoles
{
    /// <summary>Tüm yetkiler.</summary>
    public const string Admin = "Yonetici";

    /// <summary>Duyuru, haber ve etkinlik içerikleri.</summary>
    public const string Press = "Basin";

    /// <summary>Vatandaş talepleri.</summary>
    public const string WhiteDesk = "BeyazMasa";

    public static readonly IReadOnlyList<string> All = [Admin, Press, WhiteDesk];
}
