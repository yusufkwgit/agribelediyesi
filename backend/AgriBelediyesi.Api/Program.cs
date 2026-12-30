using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;
using System.Threading.RateLimiting;
using AgriBelediyesi.Api.Data;
using AgriBelediyesi.Api.Features.AuditLogs;
using AgriBelediyesi.Api.Features.Auth;
using AgriBelediyesi.Api.Features.Citizens;
using AgriBelediyesi.Api.Features.Email;
using AgriBelediyesi.Api.Features.Images;
using AgriBelediyesi.Api.Features.Notifications;
using AgriBelediyesi.Api.Features.Pharmacies;
using AgriBelediyesi.Api.Features.Requests;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.FileProviders;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.JsonWebTokens;
using Microsoft.IdentityModel.Tokens;

var builder = WebApplication.CreateBuilder(args);

if (builder.Environment.IsDevelopment())
{
    // Geliştiriciye özel gizli ayarlar; .gitignore'dadır.
    builder.Configuration.AddJsonFile("appsettings.Local.json", optional: true);
}

builder.Services.AddDbContext<AppDbContext>(options =>
    options.UseSqlServer(builder.Configuration.GetConnectionString("Default")));

builder.Services.AddIdentityCore<AppUser>(options =>
    {
        options.User.RequireUniqueEmail = true;
        options.Password.RequiredLength = 10;
        options.Lockout.MaxFailedAccessAttempts = 5;
        options.Lockout.DefaultLockoutTimeSpan = TimeSpan.FromMinutes(15);
    })
    .AddRoles<IdentityRole>()
    .AddEntityFrameworkStores<AppDbContext>()
    .AddSignInManager()
    .AddErrorDescriber<TurkishIdentityErrors>();

builder.Services.AddOptions<JwtOptions>()
    .BindConfiguration(JwtOptions.Section)
    .ValidateDataAnnotations()
    .ValidateOnStart();
builder.Services.AddSingleton(TimeProvider.System);
builder.Services.AddHttpContextAccessor();
builder.Services.AddScoped<AuditLogger>();
builder.Services.AddOptions<AuditLogOptions>()
    .BindConfiguration(AuditLogOptions.Section)
    .ValidateDataAnnotations()
    .ValidateOnStart();
builder.Services.AddHostedService<AuditLogCleaner>();
builder.Services.AddScoped<NotificationService>();
builder.Services.AddScoped<NotificationFeed>();
builder.Services.AddScoped<DutyImporter>();
builder.Services.AddScoped<TokenService>();
builder.Services.AddScoped<AccountCodes>();
builder.Services.AddEmail(builder.Configuration, builder.Environment);
builder.Services.AddSingleton<ImageStore>();
builder.Services.AddScoped<ContentImages>();
builder.Services.AddSingleton<RequestFiles>();
builder.Services.AddSingleton<VideoLinks>();

builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme).AddJwtBearer();
builder.Services.AddOptions<JwtBearerOptions>(JwtBearerDefaults.AuthenticationScheme)
    .Configure<IOptions<JwtOptions>>((bearer, jwt) =>
    {
        bearer.MapInboundClaims = false;
        bearer.TokenValidationParameters = new TokenValidationParameters
        {
            ValidIssuer = jwt.Value.Issuer,
            ValidAudience = jwt.Value.Audience,
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwt.Value.Key)),
            ValidAlgorithms = [SecurityAlgorithms.HmacSha256],
            ClockSkew = TimeSpan.FromSeconds(30),
            NameClaimType = "name",
            RoleClaimType = "role",
        };
        bearer.Events = new JwtBearerEvents
        {
            // Pasife alınan veya yetkisi değişen kullanıcı token süresinin dolmasını beklemez.
            OnTokenValidated = async context =>
            {
                var db = context.HttpContext.RequestServices.GetRequiredService<AppDbContext>();
                var id = context.Principal!.FindFirst(JwtRegisteredClaimNames.Sub)?.Value;
                var user = await db.Users.Where(u => u.Id == id)
                    .Select(u => new { u.IsActive, u.SecurityStamp })
                    .SingleOrDefaultAsync(context.HttpContext.RequestAborted);
                if (user is not { IsActive: true } ||
                    !context.Principal.HasClaim(AppClaims.Stamp, SessionStamp.Of(user.SecurityStamp)))
                {
                    context.Fail("Oturum geçersiz.");
                }
            },
        };
    });

builder.Services.AddAppPolicies();

builder.Services.AddRateLimiter(options =>
{
    options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
    AddPerMinute(AuthController.LoginRateLimit, "RateLimit:LoginPerMinute", 10);
    AddPerMinute(CitizenAccountController.RateLimit, "RateLimit:CitizenAccountPerMinute", 60);
    AddPerMinute(RequestsController.CreateRateLimit, "RateLimit:RequestsPerMinute", 10);
    AddPerMinute(RequestsController.TrackRateLimit, "RateLimit:TrackingPerMinute", 120);
    // Tek talepte altı fotoğraf olabilir; kod ve fotoğraf kimliği birlikte gerektiğinden denenerek bulunamaz.
    AddPerMinute(RequestsController.PhotoRateLimit, "RateLimit:RequestPhotosPerMinute", 600);

    // Her IP adresi için ayrı sayılır. Mobil operatörlerde birçok kişi aynı adresi
    // paylaştığından vatandaş uçlarının sınırı geniştir.
    void AddPerMinute(string policy, string setting, int defaultLimit)
    {
        var limit = builder.Configuration.GetValue(setting, defaultLimit);
        options.AddPolicy(policy, context => RateLimitPartition.GetFixedWindowLimiter(
            context.Connection.RemoteIpAddress?.ToString() ?? "unknown",
            _ => new FixedWindowRateLimiterOptions { PermitLimit = limit, Window = TimeSpan.FromMinutes(1) }));
    }
});

builder.Services.AddCors(options => options.AddDefaultPolicy(policy => policy
    .WithOrigins(builder.Configuration.GetSection("Cors:Origins").Get<string[]>() ?? [])
    .AllowAnyHeader()
    .AllowAnyMethod()
    .AllowCredentials()));

builder.Services.AddControllers().AddJsonOptions(options =>
    options.JsonSerializerOptions.Converters.Add(
        new JsonStringEnumConverter(JsonNamingPolicy.CamelCase, allowIntegerValues: false)));
builder.Services.AddProblemDetails();
builder.Services.AddOpenApi();

var app = builder.Build();

app.UseExceptionHandler();
app.UseStatusCodePages();

if (app.Environment.IsDevelopment())
{
    app.MapOpenApi().AllowAnonymous();
    app.UseSwaggerUI(options => options.SwaggerEndpoint("/openapi/v1.json", "Ağrı Belediyesi API"));
}
else
{
    app.UseHsts();
    app.UseHttpsRedirection();
}

app.UseCors();
app.UseStaticFiles(new StaticFileOptions
{
    RequestPath = ImageStore.UrlPrefix,
    FileProvider = new PhysicalFileProvider(app.Services.GetRequiredService<ImageStore>().Folder),
    // Dosya adları tekrar kullanılmaz; içerik hiç değişmez.
    OnPrepareResponse = context =>
        context.Context.Response.Headers.CacheControl = "public, max-age=31536000, immutable",
});
app.UseRateLimiter();
app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();
app.MapGet("/health", async (AppDbContext db, CancellationToken ct) =>
        await db.Database.CanConnectAsync(ct)
            ? Results.Ok(new { status = "ok" })
            : Results.StatusCode(StatusCodes.Status503ServiceUnavailable))
    .AllowAnonymous();

using (var scope = app.Services.CreateScope())
{
    // Canlı ortamda migration elle uygulanır.
    if (!app.Environment.IsProduction())
    {
        await scope.ServiceProvider.GetRequiredService<AppDbContext>().Database.MigrateAsync();
    }

    await AdminSeeder.RunAsync(scope.ServiceProvider);
}

app.Run();

public partial class Program;
