using System.Text.RegularExpressions;
using SkiaSharp;

namespace AgriBelediyesi.Api.Features.Images;

/// <summary>
/// Yüklenen görselleri diskte saklar. Her görsel küçültülüp JPEG olarak yeniden
/// kodlanır; böylece konum gibi EXIF bilgileri ve görsel olmayan içerik elenir.
/// </summary>
public partial class ImageStore
{
    public const string UrlPrefix = "/uploads";
    public const int MaxUploadBytes = 10 * 1024 * 1024;

    private const int MaxSide = 1600;
    private const long MaxPixels = 50_000_000;
    private const int JpegQuality = 85;
    private const long ReservedDiskBytes = 2L * 1024 * 1024 * 1024;

    public ImageStore(IConfiguration config, IHostEnvironment environment)
    {
        Folder = Path.GetFullPath(config["Uploads:Path"] ?? "uploads", environment.ContentRootPath);
        Directory.CreateDirectory(Folder);
        PrivateFolder = $"{Path.TrimEndingDirectorySeparator(Folder)}-ozel";
        Directory.CreateDirectory(PrivateFolder);
    }

    /// <summary>İçerik görselleri; <see cref="UrlPrefix"/> altında herkese açık sunulur.</summary>
    public string Folder { get; }

    /// <summary>
    /// Vatandaşların gönderdiği fotoğraf ve videolar. <see cref="Folder"/> içindeki her dosya herkese
    /// açık olduğundan onun yanındadır, içinde değil.
    /// </summary>
    public string PrivateFolder { get; }

    /// <summary>Görselin adresini, içerik desteklenen bir görsel değilse <c>null</c> döndürür.</summary>
    public async Task<string?> SaveAsync(byte[] upload)
    {
        var name = await WriteAsync(Folder, upload);
        return name is null ? null : $"{UrlPrefix}/{name}";
    }

    /// <summary>Dosya adını, içerik desteklenen bir görsel değilse <c>null</c> döndürür.</summary>
    public Task<string?> SavePrivateAsync(byte[] upload) => WriteAsync(PrivateFolder, upload);

    /// <summary>
    /// Videoyu olduğu gibi yazar ve dosya adını döndürür; içerik desteklenen bir video değilse
    /// <c>null</c>. Görselden farklı olarak yeniden kodlanmaz, çekim konumu dosyada kalabilir.
    /// </summary>
    public async Task<string?> SavePrivateVideoAsync(Stream upload, CancellationToken ct)
    {
        var header = new byte[12];
        var read = await upload.ReadAtLeastAsync(header, header.Length, throwOnEndOfStream: false, ct);
        if (read < header.Length || VideoExtensionOf(header) is not { } extension) return null;

        var name = $"{Guid.NewGuid():N}{extension}";
        var path = Path.Combine(PrivateFolder, name);
        try
        {
            await using var file = File.Create(path);
            await file.WriteAsync(header, ct);
            await upload.CopyToAsync(file, ct);
        }
        catch
        {
            File.Delete(path);
            throw;
        }

        return name;
    }

    /// <summary>Girişsiz gönderilen videolar diski doldurup siteyi durduramasın.</summary>
    public bool HasRoomFor(long bytes) =>
        new DriveInfo(PrivateFolder).AvailableFreeSpace - bytes > ReservedDiskBytes;

    public static string VideoContentTypeOf(string name) => Path.GetExtension(name) switch
    {
        ".webm" => "video/webm",
        ".mov" => "video/quicktime",
        _ => "video/mp4",
    };

    private static string? VideoExtensionOf(ReadOnlySpan<byte> header)
    {
        if (header.StartsWith((ReadOnlySpan<byte>)[0x1A, 0x45, 0xDF, 0xA3])) return ".webm";
        if (!header[4..8].SequenceEqual("ftyp"u8)) return null;
        var brand = header[8..12];
        // HEIC ve AVIF fotoğraflar da aynı kapsayıcıyı kullanır.
        if (brand.StartsWith("hei"u8) || brand.StartsWith("hev"u8) || brand.StartsWith("mif"u8) ||
            brand.StartsWith("msf"u8) || brand.StartsWith("avi"u8)) return null;
        return brand.SequenceEqual("qt  "u8) ? ".mov" : ".mp4";
    }

    /// <summary>Dosya yoksa <c>null</c> döndürür.</summary>
    public Stream? OpenPrivate(string name)
    {
        var path = Path.Combine(PrivateFolder, name);
        return File.Exists(path) ? File.OpenRead(path) : null;
    }

    public void DeletePrivate(string name) => File.Delete(Path.Combine(PrivateFolder, name));

    private static async Task<string?> WriteAsync(string folder, byte[] upload)
    {
        var jpeg = Normalize(upload);
        if (jpeg is null) return null;
        var name = $"{Guid.NewGuid():N}.jpg";
        await File.WriteAllBytesAsync(Path.Combine(folder, name), jpeg);
        return name;
    }

    public bool Exists(string url) => PathOf(url) is { } path && File.Exists(path);

    public void Delete(string url)
    {
        if (PathOf(url) is { } path) File.Delete(path);
    }

    // Yalnızca bu sınıfın ürettiği adlar kabul edilir; klasör dışına çıkılamaz.
    private string? PathOf(string url) =>
        UrlPattern().IsMatch(url) ? Path.Combine(Folder, url[(UrlPrefix.Length + 1)..]) : null;

    [GeneratedRegex(@"\A/uploads/[0-9a-f]{32}\.jpg\z")]
    private static partial Regex UrlPattern();

    private static byte[]? Normalize(byte[] upload)
    {
        using var data = SKData.CreateCopy(upload);
        using var codec = SKCodec.Create(data);
        if (codec is null ||
            codec.EncodedFormat is not (SKEncodedImageFormat.Jpeg or SKEncodedImageFormat.Png or SKEncodedImageFormat.Webp))
        {
            return null;
        }

        int w = codec.Info.Width, h = codec.Info.Height;
        if ((long)w * h > MaxPixels) return null;
        using var bitmap = SKBitmap.Decode(codec);
        if (bitmap is null) return null;

        var (matrix, swapped) = Orientation(codec.EncodedOrigin, w, h);
        var (width, height) = swapped ? (h, w) : (w, h);
        var scale = Math.Min(1f, (float)MaxSide / Math.Max(width, height));

        using var surface = SKSurface.Create(new SKImageInfo(
            Math.Max(1, (int)Math.Round(width * scale)), Math.Max(1, (int)Math.Round(height * scale))));
        surface.Canvas.Clear(SKColors.White); // JPEG saydamlık taşımaz.
        surface.Canvas.Scale(scale);
        surface.Canvas.Concat(matrix);
        using var source = SKImage.FromBitmap(bitmap);
        surface.Canvas.DrawImage(source, 0, 0, new SKSamplingOptions(SKFilterMode.Linear, SKMipmapMode.Linear));

        using var result = surface.Snapshot();
        using var encoded = result.Encode(SKEncodedImageFormat.Jpeg, JpegQuality);
        return encoded.ToArray();
    }

    /// <summary>EXIF yönünü piksellere uygular; EXIF silindiği için gereklidir.</summary>
    private static (SKMatrix Matrix, bool Swapped) Orientation(SKEncodedOrigin origin, int w, int h) => origin switch
    {
        SKEncodedOrigin.TopRight => (new SKMatrix(-1, 0, w, 0, 1, 0, 0, 0, 1), false),
        SKEncodedOrigin.BottomRight => (new SKMatrix(-1, 0, w, 0, -1, h, 0, 0, 1), false),
        SKEncodedOrigin.BottomLeft => (new SKMatrix(1, 0, 0, 0, -1, h, 0, 0, 1), false),
        SKEncodedOrigin.LeftTop => (new SKMatrix(0, 1, 0, 1, 0, 0, 0, 0, 1), true),
        SKEncodedOrigin.RightTop => (new SKMatrix(0, -1, h, 1, 0, 0, 0, 0, 1), true),
        SKEncodedOrigin.RightBottom => (new SKMatrix(0, -1, h, -1, 0, w, 0, 0, 1), true),
        SKEncodedOrigin.LeftBottom => (new SKMatrix(0, 1, 0, -1, 0, w, 0, 0, 1), true),
        _ => (SKMatrix.Identity, false),
    };
}
