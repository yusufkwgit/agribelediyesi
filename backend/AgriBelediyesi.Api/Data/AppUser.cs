using Microsoft.AspNetCore.Identity;

namespace AgriBelediyesi.Api.Data;

/// <summary>Panele giriş yapan personel veya mobil uygulamadaki vatandaş.</summary>
public class AppUser : IdentityUser
{
    public required string FullName { get; set; }

    /// <summary>Pasif kullanıcı giriş yapamaz ve oturumunu yenileyemez.</summary>
    public bool IsActive { get; set; } = true;

    /// <summary>Geçici şifreyle açılan hesap, şifresini değiştirene kadar başka işlem yapamaz.</summary>
    public bool MustChangePassword { get; set; }

    /// <summary>Vatandaş hesabı panele giremez ve hiçbir personel yetkisi alamaz.</summary>
    public bool IsCitizen { get; set; }

    /// <summary>Vatandaşın kayıtta KVKK aydınlatma metnini okuduğunu bildirdiği an.</summary>
    public DateTime? PrivacyNoticeReadAt { get; set; }
}
