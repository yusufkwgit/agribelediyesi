using System.ComponentModel.DataAnnotations;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Features.Announcements;

public record AnnouncementListItem(
    Guid Id, string Title, string Summary, AnnouncementCategory Category, DateTime PublishedAt);

public record AnnouncementDetail(
    Guid Id, string Title, string Summary, string Content, AnnouncementCategory Category, DateTime PublishedAt);

public record AdminAnnouncementListItem(
    Guid Id, string Title, string Summary, AnnouncementCategory Category,
    bool IsPublished, DateTime? PublishedAt, DateTime UpdatedAt);

public record AdminAnnouncementDetail(
    Guid Id, string Title, string Summary, string Content, AnnouncementCategory Category,
    bool IsPublished, DateTime? PublishedAt, DateTime UpdatedAt);

public record SaveAnnouncementRequest(
    [Required(ErrorMessage = "Başlık zorunludur.")]
    [MaxLength(200, ErrorMessage = "Başlık en fazla 200 karakter olabilir.")]
    string Title,
    [Required(ErrorMessage = "Özet zorunludur.")]
    [MaxLength(500, ErrorMessage = "Özet en fazla 500 karakter olabilir.")]
    string Summary,
    [MaxLength(20000, ErrorMessage = "Metin en fazla 20.000 karakter olabilir.")]
    string? Content,
    [Required(ErrorMessage = "Kategori zorunludur.")]
    AnnouncementCategory? Category,
    bool IsPublished);
