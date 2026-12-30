using System.ComponentModel.DataAnnotations;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Features.Neighborhoods;

public record RoadResponse(string Neighborhood, RoadState State, string? Note, DateTime UpdatedAt, DateTime ValidUntil);

public record NoticeResponse(
    Guid Id, NoticeKind Kind, string Message, bool IsCityWide, IReadOnlyList<string> Neighborhoods,
    DateTime StartsAt, DateTime EndsAt, DateTime VisibleUntil, DateTime UpdatedAt);

public record NeighborhoodStatusResponse(IReadOnlyList<RoadResponse> Roads, IReadOnlyList<NoticeResponse> Notices);

/// <param name="Road">Durum girilmemişse veya kaldırılmışsa <c>null</c>.</param>
public record AdminRoad(string Neighborhood, RoadResponse? Road, bool IsExpired);

/// <param name="State"><c>null</c> ise durum kaldırılır.</param>
public record SaveRoadsRequest(
    [Required(ErrorMessage = "En az bir mahalle seçin.")]
    [MinLength(1, ErrorMessage = "En az bir mahalle seçin.")]
    IReadOnlyList<string> Neighborhoods,
    RoadState? State,
    [MaxLength(200, ErrorMessage = "Not en fazla 200 karakter olabilir.")]
    string? Note) : IValidatableObject
{
    public IEnumerable<ValidationResult> Validate(ValidationContext context) =>
        NeighborhoodRules.Unknown(Neighborhoods, nameof(Neighborhoods));
}

public record SaveNoticeRequest(
    [Required(ErrorMessage = "Tür zorunludur.")]
    NoticeKind? Kind,
    [Required(ErrorMessage = "Açıklama zorunludur.")]
    [MaxLength(300, ErrorMessage = "Açıklama en fazla 300 karakter olabilir.")]
    string Message,
    bool IsCityWide,
    IReadOnlyList<string>? Neighborhoods,
    [Required(ErrorMessage = "Başlangıç zorunludur.")]
    DateTimeOffset? StartsAt,
    [Required(ErrorMessage = "Bitiş zorunludur.")]
    DateTimeOffset? EndsAt) : IValidatableObject
{
    private static readonly TimeSpan MaxDuration = TimeSpan.FromDays(30);

    public IEnumerable<ValidationResult> Validate(ValidationContext context)
    {
        if (EndsAt <= StartsAt)
            yield return new("Bitiş, başlangıçtan sonra olmalıdır.", [nameof(EndsAt)]);
        else if (EndsAt - StartsAt > MaxDuration)
            yield return new("Süre en fazla 30 gün olabilir.", [nameof(EndsAt)]);
        // Mahalle seçmeyi unutmak bütün şehre yayın anlamına gelmesin.
        if (!IsCityWide && Neighborhoods is not { Count: > 0 })
            yield return new("Mahalle seçin veya \"Bütün şehir\"i işaretleyin.", [nameof(Neighborhoods)]);
        foreach (var error in NeighborhoodRules.Unknown(Neighborhoods, nameof(Neighborhoods))) yield return error;
    }
}

internal static class NeighborhoodRules
{
    public static IEnumerable<ValidationResult> Unknown(IReadOnlyList<string>? names, string member)
    {
        if (names?.FirstOrDefault(n => !Data.Neighborhoods.All.Contains(n)) is { } unknown)
            yield return new($"\"{unknown}\" mahalle listesinde yok.", [member]);
    }

    public static RoadResponse ToResponse(this RoadStatus r) =>
        new(r.Neighborhood, r.State, r.Note, r.UpdatedAt, r.UpdatedAt + RoadStatus.ValidFor);

    public static NoticeResponse ToResponse(this NeighborhoodNotice n) => new(
        n.Id, n.Kind, n.Message, n.IsCityWide, n.Neighborhoods, n.StartsAt, n.EndsAt, n.VisibleUntil, n.UpdatedAt);
}
