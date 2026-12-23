# Ağrı Belediyesi

| Klasör | İçerik |
|---|---|
| `apps/mobil` | Vatandaş uygulaması (Flutter) |
| `apps/panel` | Yönetim paneli: web ve Android (Flutter) |
| `packages/ortak` | İki uygulamanın ortak kodu: tema, modeller, API istemcisi |
| `backend` | API (ASP.NET Core, SQL Server) |

## API'yi çalıştırma

1. `backend/AgriBelediyesi.Api/appsettings.Local.example.json` dosyasını aynı klasöre
   `appsettings.Local.json` adıyla kopyalayıp doldurun. Bu dosya Git'e girmez.
2. `dotnet run --project backend/AgriBelediyesi.Api --launch-profile http`
3. Swagger: http://localhost:5099/swagger

Geliştirmede veritabanı (LocalDB) ve ilk yönetici açılışta oluşturulur.
Canlı ortamda migration elle uygulanır.

## Uygulamaları çalıştırma

Önce API çalışıyor olmalı.

- Panel (web): `apps/panel` içinde `flutter run -d chrome --web-port 5500`.
  Port sabittir; API yalnızca `Cors:Origins` listesindeki adreslere izin verir.
- Mobil: `apps/mobil` içinde `flutter run`. Emülatör API'yi kendiliğinden bulur.
- USB ile bağlı telefon: önce `adb reverse tcp:5099 tcp:5099`, sonra
  `flutter run --dart-define=API_URL=http://localhost:5099`.

Yayın derlemesinde API adresi zorunludur:
`flutter build ... --dart-define=API_URL=https://...`

Web panelinin oturum cookie'si `SameSite=Strict` olduğundan canlıda panel ve API
aynı alan adı altında olmalıdır (örneğin `panel.` ve `api.` alt alan adları).

## Testler

- API: `dotnet test backend`
- Flutter: `apps/mobil`, `apps/panel` ve `packages/ortak` içinde `flutter test`
