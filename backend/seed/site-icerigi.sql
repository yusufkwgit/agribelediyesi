-- Belediye sitesindeki güncel haber ve duyurular (27 Aralık 2026). Metinler sitedeki
-- içerikten özetlenmiştir. Hepsi TASLAK eklenir; panelden kontrol edilip yayınlanır.
-- Yayınlanınca sitedeki yayın tarihi korunur.
--
-- Doğrudan değil, site-icerigi.ps1 ile çalıştırılır: önce görseller inmelidir.
--
-- Yeniden çalıştırılabilir: kimlikler sitedeki içerik numarasından (sondaki sayı)
-- türetilir ve sabittir; kayıtlı içerik, panelde değiştirilmiş olsa da atlanır.
-- Panelden silinmiş olan ise yeniden eklenir. Tarihler UTC'dir.
--
-- Bilerek alınmayanlar: içeriği açılmayan 935 numaralı haber, süresi geçmiş 2025
-- ihale duyuruları. 932'nin görselinde küçük çocukların yüzleri göründüğünden
-- haber görselsizdir.
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

DECLARE @now datetime2 = SYSUTCDATETIME();

INSERT INTO News
    (Id, Title, Summary, Content, Category, ImageUrl, IsPublished, PublishedAt, CreatedAt, UpdatedAt)
SELECT i.Id, v.Title, v.Summary, REPLACE(v.Content, N'|', CHAR(10) + CHAR(10)), v.Category,
    CASE WHEN v.HasImage = 1 THEN CONCAT('/uploads/', LOWER(REPLACE(i.Id, '-', '')), '.jpg') END,
    0, v.PublishedAt, @now, @now
FROM (VALUES
    ('946', 'Social', 1, '2026-11-25T08:15:00',
     N'Kadına yönelik şiddete karşı dayanışma paneli yapıldı',
     N'25 Kasım kapsamında Zîn Kadın Dayanışma Merkezi''nde haklar ve dayanışma konuşuldu.',
     N'25 Kasım Kadına Yönelik Şiddete Karşı Uluslararası Mücadele Günü dolayısıyla Zîn Kadın Dayanışma Merkezi''nde bir panel düzenlendi.|Panelde şiddetle mücadele, kadınların haklarına erişimi ve birlikte hareket etmenin önemi ele alındı.'),
    ('945', 'Social', 1, '2026-11-25T07:20:00',
     N'Zabıta ekipleri marketleri denetliyor',
     N'Son kullanma tarihi, fiyat etiketi, raf-kasa fiyat uyumu ve hijyen kontrol ediliyor.',
     N'Zabıta ekipleri kent genelindeki marketlerde denetimlerini sürdürüyor.|Denetimlerde ürünlerin son kullanma tarihlerine, fiyat etiketlerine, raf ve kasa fiyatlarının aynı olup olmadığına ve hijyen koşullarına bakılıyor.'),
    ('944', 'Parks', 1, '2026-11-16T07:52:00',
     N'Kelebek Parkı ve Yıldız Parkı açıldı',
     N'Hürriyet ve Fatih mahallelerindeki iki yeni park kullanıma girdi.',
     N'Hürriyet Mahallesi''ndeki Kelebek Parkı (Parqa Minmînîk) ile Fatih Mahallesi''ndeki Yıldız Parkı (Parqa Stêrk) halkın kullanımına açıldı.|Daha önce moloz bulunan atıl alanlar, çocukların oynayabileceği ve mahallelinin bir araya gelebileceği parklara dönüştürüldü.|Eşbaşkan Memet Akkuş''un vefatı nedeniyle ertelenen açılışlar onun anısına yapıldı.'),
    ('943', 'Parks', 1, '2026-11-06T13:07:00',
     N'Kentteki ağaçlarda budama çalışması sürüyor',
     N'Park ve Bahçeler ekipleri ağaçların bakımını program dahilinde yapıyor.',
     N'Park ve Bahçeler Müdürlüğü ekipleri kentteki ağaçların budama ve bakımına devam ediyor.|Çalışma, ağaçların sağlıklı büyümesi ve yeşil dokunun korunması için belirlenen programa göre yürütülüyor.'),
    ('942', 'Infrastructure', 1, '2026-11-06T13:05:00',
     N'Fırat Mahallesi 927. Sokak''ta 200 metrelik hat yenilendi',
     N'Yetersiz kalan eski hat 400 milimetrelik borularla değiştirildi.',
     N'Fırat Mahallesi 927. Sokak''ta ihtiyacı karşılamayan 200 metrelik eski hat yenilendi.|400 milimetre çapındaki yeni borularla hattın kapasitesi artırıldı.'),
    ('941', 'Infrastructure', 1, '2026-11-06T12:57:00',
     N'Kazım Karabekir Mahallesi''nde 400 metre içme suyu hattı yenilendi',
     N'Su Deposu Caddesi''ndeki hatta 500 milimetrelik borular kullanıldı.',
     N'Su ve Kanalizasyon Müdürlüğü, Kazım Karabekir Mahallesi Su Deposu Caddesi''ndeki içme suyu hattını yeniledi.|400 metrelik hatta 500 milimetre çapında borular döşendi. Çalışma, bölgenin içme suyu altyapısını güçlendirmek için yapıldı.'),
    ('940', 'Social', 1, '2026-10-28T08:41:00',
     N'Sivil toplum kuruluşlarıyla katılımcı bütçe görüşüldü',
     N'Buluşmada kentin ihtiyaçları ve bütçenin birlikte planlanması ele alındı.',
     N'Belediye, kentteki sivil toplum kuruluşlarının temsilcileriyle Katılımcı Bütçe çalışmaları kapsamında bir araya geldi.|Toplantıda yurttaşların yerel yönetime katılımı, kentin ihtiyaçlarının belirlenmesi ve kuruluşların bütçe sürecine nasıl katkı verebileceği konuşuldu.'),
    ('938', 'Social', 1, '2026-10-13T11:55:00',
     N'Kadın Kent Bostanı''nda sezonun son hasadı yapıldı',
     N'Kadınların yetiştirdiği ürünler toplandı, bu yılın hasat dönemi tamamlandı.',
     N'Zîn Kadın Dayanışma Merkezi''ne bağlı Kadın Kent Bostanı''nda yılın son hasadı yapıldı.|Bostan, kadınların birlikte üretmesine, bilgi ve deneyim paylaşmasına imkân veriyor.'),
    ('937', 'Parks', 1, '2026-10-12T11:48:00',
     N'Kente yeni bir park alanı kazandırılıyor',
     N'Park ve Bahçeler Müdürlüğü yeni parkın yapımını sürdürüyor.',
     N'Park ve Bahçeler Müdürlüğü yeni bir park alanı üzerinde çalışıyor.|Çalışmayla yeşil alanların artırılması ve halkın dinlenip buluşabileceği ortak alanların çoğaltılması amaçlanıyor.'),
    ('934', 'Infrastructure', 1, '2026-10-08T12:39:00',
     N'Fatih Mahallesi 162. Sokak''ta altyapı çalışması başladı',
     N'Sokağa 500 metre içme suyu ve kanalizasyon hattı yapılıyor.',
     N'Su ve Kanalizasyon İşleri Müdürlüğü, Fatih Mahallesi 162. Sokak''ta yeni altyapı çalışmasına başladı.|Daha önce içme suyu ve kanalizasyon altyapısı olmayan sokağa toplam 500 metre hat yapılacak.'),
    ('933', 'Infrastructure', 1, '2026-10-07T11:57:00',
     N'Asfalt çalışmaları kent genelinde devam ediyor',
     N'Fen İşleri ekipleri ihtiyaç duyulan cadde ve sokaklarda çalışıyor.',
     N'Fen İşleri Müdürlüğü ekipleri, belirlenen programa göre cadde ve sokaklarda yol hazırlığı ve asfalt serimi yapıyor.|Çalışmalar farklı mahallelerde sürecek.'),
    ('932', 'Social', 0, '2026-10-07T07:14:00',
     N'Öğrenciler hayvan barınağını ziyaret etti',
     N'4 Ekim Hayvanları Koruma Günü''nde çocuklar barınaktaki hayvanlarla buluştu.',
     N'Veteriner İşleri Müdürlüğü, 4 Ekim Hayvanları Koruma Günü kapsamında öğrenciler için barınak ziyaretleri düzenledi.|Ziyaretlerle çocuklarda hayvan sevgisi ve hayvanları koruma sorumluluğunun güçlenmesi amaçlanıyor.'),
    ('930', 'Infrastructure', 1, '2026-10-07T07:08:00',
     N'Kaldırım çalışmaları sürüyor',
     N'Yayaların daha güvenli ve rahat yürümesi için yaya yolları iyileştiriliyor.',
     N'Belediye ekipleri kaldırım çalışmalarına devam ediyor.|Çalışmayla yaya yollarının iyileştirilmesi, yayaların daha güvenli ve rahat ulaşımı hedefleniyor.'),
    ('928', 'Social', 1, '2026-10-02T12:00:00',
     N'Dört pilot mahallede halkın proje tercihleri belli oldu',
     N'Katılımcı bütçe oylamasında her mahallede öne çıkan üç proje belirlendi.',
     N'Katılımcı bütçe kapsamında Bulut, Fatih, 100. Yıl ve Kazım Karabekir mahallelerinde yapılan halk oylaması tamamlandı. En çok oy alan projeler:|Bulut: sağlık ocağı (%28), kütüphane (%15), park ve bahçe (%14)|Fatih: barınak (%37,23), park ve yeşil alan (%27,66), taziye evi (%21,28)|100. Yıl: park (%26,32), imar (%21,05), köprü (%16,37)|Kazım Karabekir: yol, asfalt ve kaldırım (%25), altyapı (%25), park ve yeşil alan (%21,88)')
) AS v (No, Category, HasImage, PublishedAt, Title, Summary, Content)
CROSS APPLY (SELECT CONVERT(uniqueidentifier, '0A9E1000-0000-4000-8000-000000000' + v.No) AS Id) i
WHERE NOT EXISTS (SELECT 1 FROM News n WHERE n.Id = i.Id);

PRINT CONCAT(@@ROWCOUNT, N' haber taslağı eklendi.');

INSERT INTO Announcements
    (Id, Title, Summary, Content, Category, IsPublished, PublishedAt, CreatedAt, UpdatedAt)
SELECT i.Id, v.Title, v.Summary, REPLACE(v.Content, N'|', CHAR(10) + CHAR(10)), 'Zoning',
    0, v.PublishedAt, @now, @now
FROM (VALUES
    ('936', '2026-10-09T10:31:00',
     N'İmar revizyonu sürecine ilişkin açıklama',
     N'Belediye, imar revizyonunun neden iptal edildiğini açıkladı.',
     N'Belediyenin açıklamasına göre imar planının bir kısmını yenilemek için başlatılan revizyon süreci, Devlet Su İşleri (DSİ) 8. Bölge Müdürlüğü''nün olumsuz görüşü nedeniyle iptal edildi.|Açıklamada, görüşün yaklaşık 12-13 ay sonra, ihaleler tamamlanmış ve çalışma son aşamaya gelmişken bildirildiği belirtildi. Revizyonun belediye tarafından bilerek iptal edildiği yönündeki iddialar reddedildi.'),
    -- Askı süresi 25 Nisan 2026'da doldu; yayınlamadan önce geçerliliği sorulmalıdır.
    ('899', '2026-03-26T07:24:00',
     N'Tehlikeli ve metruk yapılar hakkında duyuru',
     N'Yapı sahiplerine tehlikeyi gidermeleri için 30 gün süre verildi (askı tarihi 26 Mart 2026).',
     N'Teknik incelemelerde bazı mahallelerdeki yapıların metruk olduğu, güvenlik ve çevre sağlığı açısından tehlike oluşturduğu belirlendi.|3194 sayılı İmar Kanunu''nun 39. maddesi gereğince yapı sahiplerine, gerekli önlemi almaları veya yapıyı yıkmaları için 30 gün süre verildi. Süre 26 Mart 2026''da başlayan 30 günlük askı ile duyuruldu.|Süresinde giderilmeyen yapılar belediye tarafından yıkılır; masraf %20 idari pay ile ilgililerden alınır.')
) AS v (No, PublishedAt, Title, Summary, Content)
CROSS APPLY (SELECT CONVERT(uniqueidentifier, '0A9E1000-0000-4000-8000-000000000' + v.No) AS Id) i
WHERE NOT EXISTS (SELECT 1 FROM Announcements a WHERE a.Id = i.Id);

PRINT CONCAT(@@ROWCOUNT, N' duyuru taslağı eklendi.');

COMMIT;
