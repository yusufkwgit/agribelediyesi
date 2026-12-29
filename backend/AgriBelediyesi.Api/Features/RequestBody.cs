namespace AgriBelediyesi.Api.Features;

/// <summary>İstek gövdesinde doğrudan gönderilen dosyalar için.</summary>
public static class RequestBody
{
    /// <returns><paramref name="maxBytes"/> aşılırsa <c>null</c>.</returns>
    public static async Task<byte[]?> ReadFileAsync(this HttpRequest request, int maxBytes, CancellationToken ct)
    {
        using var buffer = new MemoryStream();
        var chunk = new byte[81920];
        int read;
        while ((read = await request.Body.ReadAsync(chunk, ct)) > 0)
        {
            if (buffer.Length + read > maxBytes) return null;
            buffer.Write(chunk, 0, read);
        }

        return buffer.ToArray();
    }
}
