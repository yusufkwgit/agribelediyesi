using System.ComponentModel.DataAnnotations;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Features.BusRoutes;

/// <param name="StopNames">Durak adıyla arama için, tekrarsız.</param>
public record BusRouteSummary(
    Guid Id, string Code, string Name, string StartPoint, string EndPoint, IReadOnlyList<string> StopNames);

/// <summary>Duraklar yön içinde sıralıdır; sıra listedeki yeridir.</summary>
public record BusStopDto(
    BusDirection? Direction, string Name, double? Latitude, double? Longitude);

public record BusScheduleDto(BusDirection? Direction, DayType? DayType, IReadOnlyList<TimeOnly> Departures);

public record BusRouteDetail(
    Guid Id, string Code, string Name, string StartPoint, string EndPoint, string? Description,
    IReadOnlyList<BusStopDto> Stops, IReadOnlyList<BusScheduleDto> Schedules);

public record AdminBusRouteSummary(
    Guid Id, string Code, string Name, string StartPoint, string EndPoint, bool IsActive, int SortOrder,
    int StopCount, int DepartureCount);

public record AdminBusRoute(
    Guid Id, string Code, string Name, string StartPoint, string EndPoint, string? Description,
    bool IsActive, int SortOrder, IReadOnlyList<BusStopDto> Stops, IReadOnlyList<BusScheduleDto> Schedules);

/// <summary>Hattı duraklarıyla ve sefer saatleriyle birlikte, bütünüyle değiştirir.</summary>
public record SaveBusRouteRequest(
    [Required(ErrorMessage = "Hat numarası zorunludur.")]
    [MaxLength(20, ErrorMessage = "Hat numarası en fazla 20 karakter olabilir.")]
    string Code,
    [Required(ErrorMessage = "Hat adı zorunludur.")]
    [MaxLength(150, ErrorMessage = "Hat adı en fazla 150 karakter olabilir.")]
    string Name,
    [Required(ErrorMessage = "Başlangıç noktası zorunludur.")]
    [MaxLength(150, ErrorMessage = "Başlangıç noktası en fazla 150 karakter olabilir.")]
    string StartPoint,
    [Required(ErrorMessage = "Bitiş noktası zorunludur.")]
    [MaxLength(150, ErrorMessage = "Bitiş noktası en fazla 150 karakter olabilir.")]
    string EndPoint,
    [MaxLength(1000, ErrorMessage = "Açıklama en fazla 1000 karakter olabilir.")]
    string? Description,
    bool IsActive,
    [Range(0, 9999, ErrorMessage = "Sıra 0 ile 9999 arasında olmalıdır.")]
    int SortOrder,
    [Required(ErrorMessage = "Durak listesi zorunludur.")]
    IReadOnlyList<BusStopDto> Stops,
    [Required(ErrorMessage = "Sefer listesi zorunludur.")]
    IReadOnlyList<BusScheduleDto> Schedules) : IValidatableObject
{
    private const int MaxStops = 300;
    private const int MaxDepartures = 2000;

    public IEnumerable<ValidationResult> Validate(ValidationContext context)
    {
        if (Stops.Count > MaxStops)
            yield return new ValidationResult($"Bir hatta en fazla {MaxStops} durak olabilir.", [nameof(Stops)]);
        if (Stops.Any(s => s?.Direction is null || string.IsNullOrWhiteSpace(s.Name) || s.Name.Trim().Length > 150))
        {
            yield return new ValidationResult(
                "Her durağın yönü ve en fazla 150 karakterlik adı olmalıdır.", [nameof(Stops)]);
        }

        if (Stops.Any(s => s is not null && !HasValidLocation(s)))
        {
            yield return new ValidationResult(
                "Durak konumu için geçerli enlem ve boylam birlikte girilmelidir.", [nameof(Stops)]);
        }

        if (Schedules.Any(s => s?.Direction is null || s.DayType is null || s.Departures is null))
            yield return new ValidationResult("Seferlerin yönü, günü ve saatleri olmalıdır.", [nameof(Schedules)]);
        else if (Schedules.Sum(s => s.Departures.Count) > MaxDepartures)
            yield return new ValidationResult($"Bir hatta en fazla {MaxDepartures} sefer olabilir.", [nameof(Schedules)]);
    }

    private static bool HasValidLocation(BusStopDto stop) =>
        (stop.Latitude, stop.Longitude) is (null, null) or (>= -90 and <= 90, >= -180 and <= 180);
}

public static class BusRouteMapping
{
    /// <summary>Tek haneli numaralar çift hanelilerden önce gelir: 2, 10, 10A.</summary>
    public static IOrderedQueryable<BusRoute> InListOrder(this IQueryable<BusRoute> routes) =>
        routes.OrderBy(r => r.SortOrder).ThenBy(r => r.Code.Length).ThenBy(r => r.Code);

    public static List<BusStopDto> StopDtos(this BusRoute route) => route.Stops
        .OrderBy(s => s.Direction).ThenBy(s => s.Order)
        .Select(s => new BusStopDto(s.Direction, s.Name, s.Latitude, s.Longitude))
        .ToList();

    public static List<BusScheduleDto> ScheduleDtos(this BusRoute route) => route.Schedules
        .GroupBy(s => (s.Direction, s.DayType))
        .OrderBy(g => g.Key)
        .Select(g => new BusScheduleDto(g.Key.Direction, g.Key.DayType, g.Select(s => s.DepartsAt).Order().ToList()))
        .ToList();
}
