using System.ComponentModel.DataAnnotations;
using AgriBelediyesi.Api.Data;

namespace AgriBelediyesi.Api.Features.Obituaries;

public record ObituaryResponse(
    string FullName, int? Age, string Neighborhood, DateOnly FuneralDate, FuneralStatus Status,
    string Mosque, string Cemetery, string? CondolenceAddress);

public record AdminObituary(
    Guid Id, string FullName, int? Age, string Neighborhood, DateOnly FuneralDate, FuneralStatus Status,
    string Mosque, string Cemetery, string? CondolenceAddress, bool IsPast, bool IsPublished, DateTime UpdatedAt);

public record SaveObituaryRequest(
    [Required(ErrorMessage = "Ad soyad zorunludur.")]
    [MaxLength(150, ErrorMessage = "Ad soyad en fazla 150 karakter olabilir.")]
    string FullName,
    [Range(0, 130, ErrorMessage = "Yaş 0 ile 130 arasında olmalıdır.")]
    int? Age,
    [Required(ErrorMessage = "Mahalle veya köy zorunludur.")]
    [MaxLength(150, ErrorMessage = "Mahalle en fazla 150 karakter olabilir.")]
    string Neighborhood,
    [Required(ErrorMessage = "Cenaze tarihi zorunludur.")]
    DateOnly? FuneralDate,
    [Required(ErrorMessage = "Cenaze vakti zorunludur.")]
    FuneralStatus? Status,
    [Required(ErrorMessage = "Cami zorunludur.")]
    [MaxLength(150, ErrorMessage = "Cami en fazla 150 karakter olabilir.")]
    string Mosque,
    [Required(ErrorMessage = "Mezarlık zorunludur.")]
    [MaxLength(150, ErrorMessage = "Mezarlık en fazla 150 karakter olabilir.")]
    string Cemetery,
    [MaxLength(300, ErrorMessage = "Taziye adresi en fazla 300 karakter olabilir.")]
    string? CondolenceAddress,
    bool IsPublished);
