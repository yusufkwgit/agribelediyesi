# Ağrı Belediyesi

| Klasör | İçerik |
|---|---|
| `apps/mobil` | Vatandaş uygulaması (Flutter) |
| `backend` | API (ASP.NET Core, SQL Server) |

## API'yi çalıştırma

1. `backend/AgriBelediyesi.Api/appsettings.Local.example.json` dosyasını aynı klasöre
   `appsettings.Local.json` adıyla kopyalayıp doldurun. Bu dosya Git'e girmez.
2. `dotnet run --project backend/AgriBelediyesi.Api --launch-profile http`
3. Swagger: http://localhost:5099/swagger

Geliştirmede veritabanı (LocalDB) ve ilk yönetici açılışta oluşturulur.
Canlı ortamda migration elle uygulanır.

## Testler

- API: `dotnet test backend`
- Mobil: `apps/mobil` içinde `flutter test`
