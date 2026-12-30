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

Beyaz Masa fotoğraf ve videoları herkese açık sunulmaz; aynı yerdeki `uploads-ozel` klasöründe
(`Uploads:Path` değerinin sonuna `-ozel` eklenir) durur. Kişisel veri içerebilen bu
klasörü web sunucusundan yayımlamayın, yedeğini de erişimi sınırlı bir yerde tutun.

Bir talebe en fazla 5 fotoğraf (her biri 10 MB) ve 1 video (100 MB) eklenir. Videolar
yeniden kodlanmaz; çekim konumu dosyada kalabilir. Diskte 2 GB'tan az yer kalırsa video
kabul edilmez. Canlıda API'nin önündeki sunucu 160 MB'lık isteğe izin vermelidir: IIS'te
`maxAllowedContentLength` (varsayılanı 30 MB), nginx'te `client_max_body_size`.

Görevli, çözülen talebe bir "Sonrası" fotoğrafı ekleyebilir. Bu fotoğrafı yanıt gibi
takip kodunu bilen herkes görür; yüz ve plaka görünmemelidir. Vatandaşın kendi
fotoğrafları ise yalnızca talebi gönderen hesaba açılır, takip koduyla verilmez.
Çözülen talebe 1–5 arası puan bir kez verilir: hesapla gönderilmişse yalnızca o hesap,
girişsiz gönderilmişse kodu bilen kişi puanlar. Panel ana sayfası ortalamayı gösterir.

## İşlem kayıtları

Personelin panelde yaptığı ekleme, düzenleme, yayımlama ve silmeler, kullanıcı ve
yetki değişiklikleri, girişler ve açılan Beyaz Masa talepleri `AuditLogs` tablosuna
yazılır. Yalnızca yönetici görür; panelden veya API'den değiştirilemez ve silinemez.
Şifre, vatandaşın telefonu ve talep metni yazılmaz. Aynı talebin aynı kişi tarafından
10 dakika içinde yeniden açılması ayrıca kaydedilmez.

24 aydan eski kayıtlar API açılınca ve günde bir kez kendiliğinden silinir; geri
alınamaz. Süre `AuditLogs:RetentionMonths` ayarıyla değişir (en az 1). Kesin süreyi
belediyenin KVKK sorumlusu belirlemelidir.

Panele yazan yeni bir uç eklenirse `AuditLogger` ile kaydedilmelidir.

## Bildirimler

Bildirimler şimdilik yalnızca uygulamanın içinde görünür; telefona anlık bildirim
(FCM) gönderilmez.

- Haber, duyuru veya ihale **ilk kez** yayımlanınca herkese bir bildirim oluşur.
  Düzenlenen veya yeniden yayımlanan içerik tekrar bildirilmez; yayından kalkan
  içeriğin bildirimi listeden düşer.
- Beyaz Masa bildirimleri yalnızca talebi hesabıyla gönderen vatandaşa gider.
  Yanıtın metni bildirime yazılmaz.
- Vatandaş son 30 günün bildirimlerini görür. Okundu bilgisi ve tercihler hesapta,
  girişsiz kullanımda cihazda tutulur.
- Panelden Yönetici ve Basın rolleri herkese bildirim gönderebilir; gönderim
  işlem kayıtlarına yazılır ve geri alınamaz.

Bütün bildirimler `NotificationService` üzerinden oluşur; FCM eklenirse
`Notifications` tablosuna yazılan yeni satırları gönderen bir servis yeterlidir.

## Mahalle durumu

Panelde "Mahalle Durumu" bölümünden girilir; vatandaş uygulamada mahallesini seçer ve
ana sayfadaki "Mahallem" kartında yalnızca o mahalleyi görür. Seçim cihazda kalır, API'ye
gönderilmez.

- **Yol ve kar:** Mahalleler işaretlenip "Yol kapalı", "Ekip çalışıyor" veya "Yol açık"
  seçilir. Yenilenmeyen durum 12 saat sonra uygulamadan kalkar.
- **Su kesintisi:** Tahmini bitişten 6 saat sonra kalkar; su gelince kayıt silinmelidir.
- **Kış uyarısı:** Girilen bitiş saatinde kalkar.

Taslak yoktur, kaydedilen bilgi hemen yayındadır. Uygulama öne gelince veya sayfa
yenilenince güncellenir; telefona anlık bildirim gitmez.

Mahalle listesi iki yerdedir ve aynı olmalıdır (mobil testler denetler):
`backend/AgriBelediyesi.Api/Data/Neighborhood.cs` ve
`apps/mobil/assets/data/city_guide.json`.

## Aylık nöbet tablosu (Excel)

Panelde Eczaneler → **Excel'den yükle**. Boş şablon aynı sayfadan indirilir; her satır
bir gün ve o günün nöbetçi bir eczanesidir.

- Dosya önce önizlenir. Tek bir satırda bile hata varsa hiçbir şey kaydedilmez.
- Kayıtlı olmayan eczane tablodaki ilçe, telefon ve adresle eklenir. Kayıtlı eczanenin
  farklı yazılan telefonu veya adresi güncellenir.
- Tablodaki günlerin önceki nöbeti değişir, tabloda olmayan günlere dokunulmaz.
- Saat yazılmazsa nöbet 18:00 – 08:00, pazar günü 08:00 – 08:00 sayılır.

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
6. Sitedeki haber ve duyuruları taslak olarak ekleyin:
   `powershell -ExecutionPolicy Bypass -File backend/seed/site-icerigi.ps1 -Server <sunucu> -Database <veritabanı> -Uploads <uploads klasörü>`
   Görselleri siteden indirir; kullanım izni belediyeden alınmalıdır. Tekrar
   çalıştırmak çift kayıt oluşturmaz, panelden silinmiş olanı geri getirir.
7. Yeni API sürümünü başlatın. Hiç yönetici yoksa ilk yönetici `Admin:Email` ve
   `Admin:Password` ayarlarından bu açılışta oluşur; sonra bu ayarları kaldırın.

`-f 65001` Türkçe karakterler, `-I` filtreli indeksler, `-b` ise hatada durmak için
gereklidir.

### Sunum için örnek veri

`backend/seed/ornek-veri.sql` otobüs hattı, nöbetçi eczane, etkinlik ve vefat ilanı
ekranlarına adında "ÖRNEK" yazan, yayında kayıtlar ekler. Canlıda çalıştırılmaz.
Eczaneler gerçektir ama nöbetleri uydurmadır; bu liste halka gösterilmemelidir.
Vefat ilanları üç günde listeden düştüğünden sunum sabahı önce
`ornek-veri-sil.sql`, sonra `ornek-veri.sql` çalıştırın. Sunumdan sonra
`ornek-veri-sil.sql` hepsini siler.

## Kürtçe (Kurmancî) dil desteği

Dil, uygulamada Profil → "Dil / Ziman" bölümünden seçilir ve cihazda saklanır; varsayılan
Türkçedir. Çeviriler tek dosyadadır: `apps/mobil/lib/core/localization/kurmanji.dart`.
Solda Türkçe metin, sağda Kürtçesi yazar; düzeltirken yalnızca sağdaki değiştirilir.
Orada olmayan metin Türkçe görünür.

Çeviriler yayından önce Kurmancî bilen biri tarafından okunmalıdır. KVKK metinleri, API
mesajları ve panelden girilen içerik Türkçedir.

## Uygulamaları çalıştırma

Önce API çalışıyor olmalı.

- Panel (web): `apps/panel` içinde `flutter run -d chrome --web-port 5500`.
  Port sabittir; API yalnızca `Cors:Origins` listesindeki adreslere izin verir.
- Mobil: `apps/mobil` içinde `flutter run`. Emülatör API'yi kendiliğinden bulur.
- Mobil (Chrome): `apps/mobil` içinde `flutter run -d chrome --web-port 5501`. Başka
  portta API isteği CORS nedeniyle engellenir ve içerik gelmez.
- USB ile bağlı telefon: önce `adb reverse tcp:5099 tcp:5099`, sonra
  `flutter run --dart-define=API_URL=http://localhost:5099`.

Yayın derlemesinde API adresi zorunludur:
`flutter build ... --dart-define=API_URL=https://...`

Web panelinin oturum cookie'si `SameSite=Strict` olduğundan canlıda panel ve API
aynı alan adı altında olmalıdır (örneğin `panel.` ve `api.` alt alan adları).

## Testler

- API: `dotnet test backend`
- Flutter: `apps/mobil`, `apps/panel` ve `packages/ortak` içinde `flutter test`
