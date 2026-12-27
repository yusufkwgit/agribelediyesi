using System.ComponentModel.DataAnnotations;
using System.Net;
using System.Net.Mail;
using System.Threading.Channels;
using Microsoft.Extensions.Options;

namespace AgriBelediyesi.Api.Features.Email;

public class SmtpOptions
{
    public const string Section = "Smtp";

    [Required] public string Host { get; set; } = "";
    [Range(1, 65535)] public int Port { get; set; } = 587;
    [Required, EmailAddress] public string From { get; set; } = "";
    public string? User { get; set; }

    /// <summary>Depoya yazılmaz; ortam ayarından gelir.</summary>
    public string? Password { get; set; }

    /// <summary>STARTTLS. Kapalıyken şifre ve kodlar ağda açık gider.</summary>
    public bool UseTls { get; set; } = true;
}

/// <summary>İletileri arka planda sırayla gönderir. Ulaşmayan kod için vatandaş yenisini ister.</summary>
public class SmtpEmailSender(IOptions<SmtpOptions> options, ILogger<SmtpEmailSender> logger)
    : BackgroundService, IEmailSender
{
    private static readonly TimeSpan SendTimeout = TimeSpan.FromSeconds(30);

    private readonly SmtpOptions _options = options.Value;
    private readonly Channel<EmailMessage> _queue = Channel.CreateBounded<EmailMessage>(1000);

    public bool IsAvailable => true;

    public void Send(EmailMessage message)
    {
        if (!_queue.Writer.TryWrite(message)) logger.LogError("E-posta sırası dolu; ileti gönderilmedi.");
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        await foreach (var message in _queue.Reader.ReadAllAsync(stoppingToken))
        {
            try
            {
                using var timeout = CancellationTokenSource.CreateLinkedTokenSource(stoppingToken);
                timeout.CancelAfter(SendTimeout);
                await SendAsync(message, timeout.Token);
            }
            catch (Exception error) when (!stoppingToken.IsCancellationRequested)
            {
                // Adres ve kod günlüğe yazılmaz.
                logger.LogError(error, "E-posta gönderilemedi.");
            }
        }
    }

    private async Task SendAsync(EmailMessage message, CancellationToken ct)
    {
        using var client = new SmtpClient(_options.Host, _options.Port) { EnableSsl = _options.UseTls };
        if (!string.IsNullOrEmpty(_options.User))
            client.Credentials = new NetworkCredential(_options.User, _options.Password);
        using var mail = new MailMessage(
            new MailAddress(_options.From, "Ağrı Belediyesi"), new MailAddress(message.To))
        {
            Subject = message.Subject,
            Body = message.Body,
        };
        await client.SendMailAsync(mail, ct);
    }
}
