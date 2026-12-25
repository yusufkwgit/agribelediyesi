using System.ComponentModel.DataAnnotations;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Features.News;

public record NewsListItem(
    Guid Id, string Title, string Summary, NewsCategory Category, string? ImageUrl, DateTime PublishedAt);

public record NewsDetail(
    Guid Id, string Title, string Summary, string Content, NewsCategory Category, string? ImageUrl,
    DateTime PublishedAt);

public record AdminNewsListItem(
    Guid Id, string Title, string Summary, NewsCategory Category, string? ImageUrl,
    bool IsPublished, DateTime? PublishedAt, DateTime UpdatedAt);

public record AdminNewsDetail(
    Guid Id, string Title, string Summary, string Content, NewsCategory Category, string? ImageUrl,
    bool IsPublished, DateTime? PublishedAt, DateTime UpdatedAt);

/// <param name="ImageUrl"><c>/api/admin/images</c> yanıtındaki adres.</param>
public record SaveNewsRequest(
    [Required(ErrorMessage = "Başlık zorunludur.")]
    [MaxLength(200, ErrorMessage = "Başlık en fazla 200 karakter olabilir.")]
    string Title,
    [Required(ErrorMessage = "Özet zorunludur.")]
    [MaxLength(500, ErrorMessage = "Özet en fazla 500 karakter olabilir.")]
    string Summary,
    [MaxLength(20000, ErrorMessage = "Metin en fazla 20.000 karakter olabilir.")]
    string? Content,
    [Required(ErrorMessage = "Kategori zorunludur.")]
    NewsCategory? Category,
    string? ImageUrl,
    bool IsPublished);
