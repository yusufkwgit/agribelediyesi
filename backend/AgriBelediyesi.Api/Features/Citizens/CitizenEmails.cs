using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.Email;

namespace AgriBelediyesi.Api.Features.Citizens;

public static class CitizenEmails
{
    public static EmailMessage Code(string to, AccountCodePurpose purpose, string code)
    {
        var isReset = purpose == AccountCodePurpose.ResetPassword;
        return new EmailMessage(
            to,
            isReset ? "Şifre sıfırlama kodunuz" : "Doğrulama kodunuz",
            $"""
             Ağrı Belediyesi uygulaması {(isReset ? "şifre sıfırlama" : "doğrulama")} kodunuz: {code}

             Kod {AccountCodes.LifetimeMinutes} dakika geçerlidir. Kimseyle paylaşmayın; belediye sizden bu kodu istemez.
             Bu işlemi siz başlatmadıysanız iletiyi yok sayın.
             """);
    }

    public static EmailMessage AccountExists(string to) => new(
        to,
        "Bu e-posta zaten kayıtlı",
        """
        Ağrı Belediyesi uygulamasında bu adresle yeni hesap açılmak istendi, ancak adres zaten kayıtlı.

        Hesabınız varsa giriş yapabilir, şifrenizi unuttuysanız uygulamadan yenileyebilirsiniz.
        Bu işlemi siz başlatmadıysanız iletiyi yok sayın.
        """);
}
