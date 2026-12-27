# Ağrı Belediyesi

| Klasör | İçerik |
|---|---|
| `apps/mobil` | Vatandaş uygulaması (Flutter) |
| `apps/panel` | Yönetim paneli: web ve Android (Flutter) |
| `packages/ortak` | İki uygulamanın ortak kodu: tema, modeller, API istemcisi |
| `backend` | API (ASP.NET Core 10, SQL Server) |

## API'yi çalıştırma

1. `backend/AgriBelediyesi.Api/appsettings.Local.example.json` dosyasını aynı klasöre
   `appsettings.Local.json` adıyla kopyalayıp doldurun. Bu dosya Git'e girmez.
2. `dotnet run --project backend/AgriBelediyesi.Api --launch-profile http`
3. Swagger: http://localhost:5099/swagger

Geliştirmede veritabanı (LocalDB) ve ilk yönetici açılışta oluşturulur.
Canlı ortamda migration elle uygulanır.

Diğer kullanıcıları yönetici panelden ekler. API bir geçici şifre üretir; kullanıcı ilk
girişte kendi şifresini belirler. Yetkisi veya durumu değişen kullanıcının açık
oturumları hemen kapanır.

Yüklenen görseller varsayılan olarak `backend/AgriBelediyesi.Api/uploads` klasöründe
tutulur ve Git'e girmez. Canlıda `Uploads:Path` ile uygulama klasörünün dışında bir
yer verin (yeni sürüm yüklenirken silinmesin) ve bu klasörü veritabanıyla birlikte
yedekleyin.

Beyaz Masa fotoğrafları herkese açık sunulmaz; aynı yerdeki `uploads-ozel` klasöründe
(`Uploads:Path` değerinin sonuna `-ozel` eklenir) durur. Kişisel veri içerebilen bu
klasörü web sunucusundan yayımlamayın, yedeğini de erişimi sınırlı bir yerde tutun.

## Vatandaş hesabı ve e-posta

Mobil uygulamada giriş isteğe bağlıdır. Vatandaş hesapları personelinkilerden ayrıdır:
panele giremez, paneldeki kullanıcı listesinde görünmez.

Doğrulama ve şifre sıfırlama kodları e-postayla gider. Geliştirmede SMTP ayarı yoksa
ileti gönderilmez, **API günlüğüne yazılır** (`E-POSTA (gönderilmedi)` kutusunu arayın).
Diğer ortamlarda kodlar günlüğe yazılmaz; SMTP ayarlanana kadar kayıt ve şifre
sıfırlama 503 döner. Ayarlar (şifreyi depoya yazmayın):

```
Smtp__Host=smtp.ornek.bel.tr
Smtp__Port=587
Smtp__From=uygulama@ornek.bel.tr
Smtp__User=...
Smtp__Password=...
```

Yayından önce uygulamadaki KVKK aydınlatma metni belediyenin onayladığı metinle
değiştirilmelidir: `privacy_notice_page.dart`.

## Canlı veritabanı: migration ve seed sırası

API canlıda migration çalıştırmaz. Sıra önemlidir:

1. Veritabanının (ve varsa `Uploads:Path` klasörünün) yedeğini alın, API'yi durdurun.
2. Migration betiğini geliştirme bilgisayarında üretin (`dotnet-ef`
   aracını bir kez `dotnet tool restore` kurar).
   Betik yalnızca eksik migration'ları uygular:

   ```powershell
   $env:ASPNETCORE_ENVIRONMENT = "Development"
   dotnet ef migrations script --idempotent --project backend/AgriBelediyesi.Api -o migrations.sql
   ```

3. Betiği uygulayın. Tabloları ve rolleri oluşturur:
   `sqlcmd -S <sunucu> -d <veritabanı> -I -b -f 65001 -i migrations.sql`
4. İhale ilanlarını ekleyin (bir kez):
   `sqlcmd -S <sunucu> -d <veritabanı> -I -b -f 65001 -i backend/seed/ihaleler.sql`
   Aynı bağlantılı ilanı tekrar eklemez, ama panelden silinmiş olanı geri getirir.
5. Başvuru rehberini ekleyin (bir kez):
   `sqlcmd -S <sunucu> -d <veritabanı> -I -b -f 65001 -i backend/seed/basvuru-rehberi.sql`
   Rehberler taslak gelir. İlgili müdürlük panelden kontrol edip yayınlamalıdır;
   özellikle bakılacak yerler dosyanın başında yazar.
6. Yeni API sürümünü başlatın. Hiç yönetici yoksa ilk yönetici `Admin:Email` ve
   `Admin:Password` ayarlarından bu açılışta oluşur; sonra bu ayarları kaldırın.

`-f 65001` Türkçe karakterler, `-I` filtreli indeksler, `-b` ise hatada durmak için
gereklidir.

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
