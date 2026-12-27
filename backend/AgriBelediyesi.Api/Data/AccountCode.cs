namespace AgriBelediyesi.Api.Data;

public enum AccountCodePurpose
{
    ConfirmEmail,
    ResetPassword,

    /// <summary>Kod taşımayan "hesabınız zaten var" iletisi; yalnızca gönderim sınırı için kaydedilir.</summary>
    AccountExists,
}

/// <summary>Vatandaşa e-postayla gönderilen tek kullanımlık kod.</summary>
public class AccountCode
{
    public Guid Id { get; set; }
    public required string UserId { get; set; }
    public AccountCodePurpose Purpose { get; set; }

    /// <summary>Kodun özeti; kendisi veritabanında tutulmaz.</summary>
    public required string CodeHash { get; set; }

    public DateTime CreatedAt { get; set; }
    public DateTime ExpiresAt { get; set; }
    public DateTime? UsedAt { get; set; }

    /// <summary>Doğru ve yanlış bütün denemeler.</summary>
    public int Attempts { get; set; }
}
