namespace AgriBelediyesi.Api.Features.Email;

public record EmailMessage(string To, string Subject, string Body);

public interface IEmailSender
{
    /// <summary><c>false</c> ise e-posta ayarlanmamıştır; koda dayanan işlemler başlatılmaz.</summary>
    bool IsAvailable { get; }

    /// <summary>
    /// İletiyi sıraya alır ve beklemez. Beklenseydi yanıt süresinden adresin
    /// kayıtlı olup olmadığı anlaşılırdı.
    /// </summary>
    void Send(EmailMessage message);
}

public static class EmailSetup
{
    /// <summary>
    /// SMTP ayarlıysa gerçek e-posta gönderilir. Değilse iletiler geliştirmede günlüğe
    /// yazılır; diğer ortamlarda kod günlüğe asla düşmez, işlem reddedilir.
    /// </summary>
    public static IServiceCollection AddEmail(
        this IServiceCollection services, IConfiguration configuration, IHostEnvironment environment)
    {
        if (!string.IsNullOrWhiteSpace(configuration[$"{SmtpOptions.Section}:Host"]))
        {
            services.AddOptions<SmtpOptions>()
                .BindConfiguration(SmtpOptions.Section)
                .ValidateDataAnnotations()
                .ValidateOnStart();
            services.AddSingleton<SmtpEmailSender>();
            services.AddSingleton<IEmailSender>(p => p.GetRequiredService<SmtpEmailSender>());
            services.AddHostedService(p => p.GetRequiredService<SmtpEmailSender>());
        }
        else if (environment.IsDevelopment())
        {
            services.AddSingleton<IEmailSender, LogEmailSender>();
        }
        else
        {
            services.AddSingleton<IEmailSender, UnavailableEmailSender>();
        }

        return services;
    }
}

/// <summary>Yalnızca yerel geliştirme: iletiyi API günlüğüne yazar.</summary>
public class LogEmailSender(ILogger<LogEmailSender> logger) : IEmailSender
{
    public bool IsAvailable => true;

    public void Send(EmailMessage message) => logger.LogInformation(
        """

        ==================== E-POSTA (gönderilmedi) ====================
        Kime : {To}
        Konu : {Subject}

        {Body}
        ================================================================
        """, message.To, message.Subject, message.Body);
}

public class UnavailableEmailSender : IEmailSender
{
    public bool IsAvailable => false;

    public void Send(EmailMessage message) =>
        throw new InvalidOperationException("Smtp ayarları girilmeden e-posta gönderilemez.");
}
