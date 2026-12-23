namespace AgriBelediyesi.Api.Data;

public class RefreshToken
{
    public Guid Id { get; set; }

    /// <summary>Aynı girişten türeyen token'ları birbirine bağlar.</summary>
    public Guid SessionId { get; set; }

    public required string UserId { get; set; }
    public AppUser? User { get; set; }

    /// <summary>Token'ın SHA-256 özeti; kendisi veritabanında tutulmaz.</summary>
    public required string TokenHash { get; set; }

    public DateTime CreatedAt { get; set; }
    public DateTime ExpiresAt { get; set; }
    public DateTime? RevokedAt { get; set; }
}
