using System.Net.Http.Headers;

namespace AgriBelediyesi.Api.Tests;

/// <summary>Vatandaş uygulamasının ve panelin gönderdiği talep formları.</summary>
public static class RequestForm
{
    /// <param name="fields">Anonim nesne; <c>null</c> alanlar gönderilmez.</param>
    public static MultipartFormDataContent From(object fields, byte[][]? photos = null, byte[]? video = null,
        byte[]? afterPhoto = null)
    {
        var form = new MultipartFormDataContent();
        foreach (var property in fields.GetType().GetProperties())
        {
            if (property.GetValue(fields) is { } value)
                form.Add(new StringContent(value.ToString()!), property.Name);
        }

        foreach (var photo in photos ?? []) form.Add(File(photo), "photos", "foto.jpg");
        if (video is not null) form.Add(File(video), "video", "video.mp4");
        if (afterPhoto is not null) form.Add(File(afterPhoto), "afterPhoto", "foto.jpg");
        return form;
    }

    private static ByteArrayContent File(byte[] bytes)
    {
        var content = new ByteArrayContent(bytes);
        content.Headers.ContentType = new MediaTypeHeaderValue("application/octet-stream");
        return content;
    }
}
