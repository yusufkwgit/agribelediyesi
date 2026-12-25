-- Belediye sitesindeki "Başvuru Rehberi" sayfalarından (25 Aralık 2026) telefonda
-- okunacak biçimde özetlenen 6 rehber. AddApplicationGuides migration'ından sonra çalıştırılır.
--
-- Hepsi TASLAK olarak eklenir: sitedeki bilgilerin bir kısmı eski olabilir. İlgili
-- müdürlük panelden kontrol edip yayınlamalıdır. Özellikle bakılacaklar:
--   * İmar: proje nüsha sayıları, oda belgeleri ve deprem yönetmeliği (site 1998 tarihlisini anıyor).
--   * Nikah: evlenme yaşı, sağlık raporu ve soyadı kuralları.
--   * Su: fatura itirazında başvurulacak kurum (sitedeki müdürlük artık bu adla yok).
--   * Emlak: şirketlerden istenen belgeler (sitedeki metin yarım kalmış).
--
-- Yeniden çalıştırılabilir: aynı adlı rehber varsa atlanır. Panelden silinmiş veya adı
-- değiştirilmiş bir rehber ise yeniden eklenir.
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @now datetime2 = SYSUTCDATETIME();
DECLARE @nl nchar(1) = NCHAR(10);
DECLARE @new TABLE (Id uniqueidentifier, Title nvarchar(150));

BEGIN TRANSACTION;

INSERT INTO ApplicationGuides (Id, Title, Summary, Phone, OnlineUrl, SortOrder, IsPublished, UpdatedAt)
OUTPUT inserted.Id, inserted.Title INTO @new
SELECT NEWID(), v.Title, v.Summary, NULL, v.OnlineUrl, v.SortOrder, 0, @now
FROM (VALUES
    (N'Nikah İşlemleri', N'Başvuru, gerekli belgeler ve izin belgesi', NULL, 1),
    (N'Su Abonelik İşlemleri', N'Yeni abonelik, isim değişikliği, iptal ve sayaç',
     N'https://www.turkiye.gov.tr/agri-belediyesi-yeni-abonelik-abonelik-devri-isim-degisikligi-basvurusu-ve-takibi', 2),
    (N'İmar Ruhsat İşlemleri', N'İşyeri, yapı ve iskân ruhsatları', NULL, 3),
    (N'Emlak Beyan Bildirim İşlemleri', N'Şahıs ve şirketler için emlak beyanı',
     N'https://ebelediye.agri.bel.tr/', 4),
    (N'Çevre Temizlik İşlemleri', N'İşyeri açılışı, kapanışı ve adres değişikliği',
     N'https://ebelediye.agri.bel.tr/ect-declaration', 5),
    (N'Cenaze ve Defin İşlemleri', N'Gömme izin belgesi nereden alınır?', NULL, 6)
) AS v (Title, Summary, OnlineUrl, SortOrder)
WHERE NOT EXISTS (SELECT 1 FROM ApplicationGuides g WHERE g.Title = v.Title);

-- Metinde "|" satır sonudur.
INSERT INTO ApplicationGuideSections (Id, ApplicationGuideId, [Order], Title, Body)
SELECT NEWID(), n.Id, v.[Order], v.Title, REPLACE(v.Body, N'|', @nl)
FROM (VALUES
    (N'Nikah İşlemleri', 1, N'Nereye başvurulur?',
     N'Çiftlerden birinin oturduğu yerdeki evlendirme memurluğuna birlikte başvurulur.|Taraflardan biri gelemiyorsa beyannamedeki imzasının onaylanmış olması gerekir. Özel vekâletname ile de başvurulabilir.'),
    (N'Nikah İşlemleri', 2, N'Gerekli belgeler',
     N'- Fotoğraflı kimlik|- Nüfus kayıt örneği|- Evlenme beyannamesi (evlendirme biriminden alınır)|- Her iki taraf için 4''er biyometrik fotoğraf|- Resmî sağlık kuruluşundan sağlık raporu|- Yaşı küçük olanlar için rıza belgesi|Memur gerek görürse nüfus idaresinden evlenme ehliyet belgesi de isteyebilir.'),
    (N'Nikah İşlemleri', 3, N'Evlenme yaşı ve rıza belgesi',
     N'- 18 yaşını dolduranlar kendi istekleriyle evlenebilir.|- 17 yaşını dolduranlar için yasal temsilcinin izni gerekir.|- 16 yaşını dolduranlar olağanüstü durumlarda yalnızca hâkim kararıyla evlenebilir.|Rıza belgesi beyannamenin arkasındadır. Anne, baba veya vasi bunu memurun önünde imzalayabilir. Vasi imzalıyorsa mahkeme kararı da eklenir.'),
    (N'Nikah İşlemleri', 4, N'Yabancı uyruklu biriyle evlilik',
     N'Yabancı uyruklu kişi, evli olmadığını gösteren Türkçe evlenme ehliyet belgesini bağlı olduğu konsolosluktan alır.|Diğer kurallar Türk vatandaşlarıyla aynıdır.'),
    (N'Nikah İşlemleri', 5, N'Nikâhı başka şehirde kıymak',
     N'Dosyası tamamlanan çiftlere istedikleri takdirde evlenme izin belgesi verilir. Bu belgeyle yurt içinde veya dışında yetkili makam önünde evlenilebilir.|Belge 6 ay geçerlidir.'),
    (N'Nikah İşlemleri', 6, N'Evlilikten sonra soyadı',
     N'Önceki soyadını da kullanmak isteyen kadın, evlendirme memurluğuna yazılı olarak başvurur.'),

    (N'Su Abonelik İşlemleri', 1, N'Yeni abonelik',
     N'- Yapı kullanma izin belgesi ve fotokopisi|- Numarataj belgesi veya krokisi ve fotokopisi|- Tapu ve fotokopisi|- Kimlik ve fotokopisi|- Su ve kanal katılım belgesi|Ücret, yerinde yapılan keşiften sonra belirlenir. Sayacı abone, belediyenin kabul ettiği standarda uygun olarak kendisi alır.'),
    (N'Su Abonelik İşlemleri', 2, N'İsim değişikliği',
     N'- Dilekçe|- Kimlik fotokopisi|- Tapu veya ikametgâh belgesi|Önceki borçlar ödendikten sonra teminat ve işlem ücreti alınır, yeni isme sözleşme yapılır.'),
    (N'Su Abonelik İşlemleri', 3, N'Abonelik iptali',
     N'- Belediyeye dilekçe verilir.|- Varsa bütün borçlar ödenir.|- Sayaç söküldükten sonra teminat iade edilir.'),
    (N'Su Abonelik İşlemleri', 4, N'Geçici kapatma ve yeniden açma',
     N'Bir süre kullanılmayacak yer için geçici kapatma yapılabilir. Abonelikte borç olmamalıdır; sayaç sökülmez ve bu sürede tüketim faturası çıkmaz.|Kendi isteğiyle kapattıran abone yeniden başvurunca suyu açılır. Borç nedeniyle kesilen su, ödeme yapılınca açılır.'),
    (N'Su Abonelik İşlemleri', 5, N'Bozuk sayaç ve yüksek fatura',
     N'Bozuk sayaç için belediyeye yazılı başvurulur; sayaç değiştirilir ve ölçülemeyen dönem kıyasla hesaplanır.|Faturanızı yüksek buluyorsanız önce belediyeye başvurun. Sayacınız incelemeye gönderilir. Sayaç bozuk çıkarsa fazla ödeme iade edilir veya sonraki faturalardan düşülür.'),
    (N'Su Abonelik İşlemleri', 6, N'Apartmanda ortak veya ayrı sayaç',
     N'Ayrı sayaçlardan tek sayaca ya da tek sayaçtan ayrı sayaçlara geçmek için apartman genel kurulu kararıyla başvurulur.'),
    (N'Su Abonelik İşlemleri', 7, N'Kuyu suyu kullananlar',
     N'Kuyu suyu kullanılan yerler için atık su aboneliği sözleşmesi yapılması zorunludur. Abonelik ücreti ilk faturaya eklenir.'),

    (N'İmar Ruhsat İşlemleri', 1, N'Sıhhi işyeri açma ruhsatı',
     N'- Başvuru formu|- Kimlik fotokopisi ve ikametgâh|- ÇTV kaydı|- Vergi levhası fotokopisi|- 2 fotoğraf|- Ustalık veya satış elemanı belgesi|- Kira kontratı|- Esnaf sicil, ticaret odası veya sanayi odası kaydı|- Ticaret sicil gazetesi ve imza sirküleri|- Tapu fotokopisi|- İtfaiye raporu|- İmar yazısı'),
    (N'İmar Ruhsat İşlemleri', 2, N'2. ve 3. sınıf gayrisıhhi müessese ruhsatı',
     N'- Başvuru formu|- Kimlik fotokopisi ve ikametgâh|- ÇTV kaydı|- Vergi levhası fotokopisi|- 2 fotoğraf|- Ustalık belgesi|- Kira kontratı fotokopisi|- Esnaf sicil, ticaret odası veya sanayi odası kaydı|- Ticaret sicil gazetesi ve imza sirküleri|- Motor beyannamesi (motor çalıştırılacaksa)|- Tapu fotokopisi ve yapı kullanma izin belgesi|- İtfaiye raporu|- İmar yazısı|- ÇED raporu (fabrikalar için)|- İş akım şeması ve vaziyet planı'),
    (N'İmar Ruhsat İşlemleri', 3, N'Umuma açık eğlence ve istirahat yeri ruhsatı',
     N'- Başvuru formu|- Kimlik fotokopisi ve ikametgâh|- Vergi levhası fotokopisi|- 4 fotoğraf|- Kira kontratı fotokopisi|- Esnaf sicil, ticaret odası veya sanayi odası kaydı|- Ticaret sicil gazetesi ve imza sirküleri|- Tapu fotokopisi veya yapı kullanma izin belgesi|- İtfaiye raporu|- İmar yazısı|- Sağlık raporu|- Adli sicil belgesi|- Sosyal güvenlik belgesi|- Vukuatlı nüfus kayıt örneği'),
    (N'İmar Ruhsat İşlemleri', 4, N'Tatil günü, canlı müzik ve mesul müdür belgeleri',
     N'Tatil günleri çalışma ruhsatı:|- Harç makbuzu|- İşyeri açma ruhsatı|Canlı müzik izni:|- İşyeri açma ruhsatı|- Ses ölçüm raporu|- Taahhütname|Mesul müdür belgesi:|- İşyeri ruhsatı|- Kimlik fotokopisi|- Adli sicil belgesi|- Vukuatlı nüfus kaydı'),
    (N'İmar Ruhsat İşlemleri', 5, N'Ölçü ve tartı aletleri damgası',
     N'- Beyanname|- Ödeme makbuzu'),
    (N'İmar Ruhsat İşlemleri', 6, N'İmar durumu belgesi',
     N'- Dilekçe|- Tapu fotokopisi|- Röperli kroki'),
    (N'İmar Ruhsat İşlemleri', 7, N'İmar planı değişikliği ve itiraz',
     N'Parsel sahibinin değişiklik talebi:|- Dilekçe, tapu ve kimlik fotokopisi|- Son 1 yıl içinde alınmış imar durumu|- Etkilenen diğer parsel sahiplerinin noter onaylı muvafakatnameleri|- Gerekli kurum görüşleri|- Gerekçeli rapor ve teklif plan|Askıdaki plana itiraz (30 gün içinde):|- Tapu ve çap|- İtiraz raporu ve dilekçe|- Varsa plan teklifi'),
    (N'İmar Ruhsat İşlemleri', 8, N'Yeni yapı ruhsatı',
     N'Mal sahibi ve arsa:|- Başvuru dilekçesi|- Kimlik fotokopisi, adres ve telefon|- İnşaatın açık adresi ve numarataj|- Tapu senedi|- İmar durumu, röperli kroki, plankote ve istikamet rölevesi|- Harç bedeli|Projeler (4''er nüsha):|- Mimari, betonarme ve statik hesaplar|- Elektrik ve telefon|- Sıhhi tesisat, kalorifer ve ısı yalıtımı|- Zemin etüdü raporu|Yapı denetim:|- İzin belgesi, hizmet sözleşmesi ve taahhütname|- Yapı bilgi formu|- Sözleşmenin 1. taksiti|- Denetçi ve kontrol mühendislerinin ikametgâhları|Müteahhit:|- Mal sahibiyle sözleşme|- Vergi levhası ve ticaret sicil tasdiknamesi|- Noter taahhütnamesi|Oda durum belgeleri:|- Mimarlar Odası|- İnşaat, Elektrik ve Makine Mühendisleri Odaları'),
    (N'İmar Ruhsat İşlemleri', 9, N'Tadilat ve süre uzatma (temdit) ruhsatı',
     N'Tadilat:|- Dilekçe ve eski dosya|- Mimari proje (4 nüsha)|- Yapının statiği değişiyorsa statik hesap|- Zemin etüdü|Temdit, 5 yıllık süre dolmadıysa:|- Dilekçe ve eski dosya|Temdit, 5 yıllık süre dolduysa ayrıca:|- Bina işlenmesi|- Zemin etüdü|- Beton basınç deneyleri|- Deprem yönetmeliğine göre statik tahkik'),
    (N'İmar Ruhsat İşlemleri', 10, N'Yapı kullanma izni (iskân)',
     N'- Dilekçe|- Teknik rapor|- Kat irtifakı tapusu|- Ruhsat fotokopisi|Bina yerinde incelenir. Projeye uygunsa vergi dairesi, sosyal güvenlik kurumu, emlak bürosu ve sığınak varsa sivil savunma için ilişik kesme yazıları hazırlanır.'),
    (N'İmar Ruhsat İşlemleri', 11, N'İfraz, tevhit ve hisseli arsa satışı',
     N'İfraz ve tevhit:|- Dilekçe|- İmar durumu|- Değişiklik tasarımı folyesi|- Tapu ve çap|Belediye hisseli arsanın satışı:|- Dilekçe|- Tapu fotokopisi'),

    (N'Emlak Beyan Bildirim İşlemleri', 1, N'Şahıslar',
     N'- Kimlik fotokopisi|- Oturma veya inşaat ruhsatı|- Tapu fotokopisi|- Doldurulmuş beyanname'),
    (N'Emlak Beyan Bildirim İşlemleri', 2, N'Şirketler',
     N'- Kimlik fotokopisi|- Oturma veya inşaat ruhsatı|- Tapu fotokopisi|- Doldurulmuş beyanname|- Yetki belgesi|- Şirket kaşesi'),

    (N'Çevre Temizlik İşlemleri', 1, N'Şahıslar',
     N'- Maliye yoklama fişi (işe başlama)|- Dilekçe|- Beyanname'),
    (N'Çevre Temizlik İşlemleri', 2, N'Şirketler',
     N'- Maliye yoklama fişi (işe başlama)|- Dilekçe|- Beyanname|- Yetki belgesi|- Şirket kaşesi'),
    (N'Çevre Temizlik İşlemleri', 3, N'İşi bırakma veya adres değişikliği',
     N'- İşi bırakanlar için maliyeden işi terk belgesi|- Taşınanlar için maliyenin adres değişikliği yoklaması'),

    (N'Cenaze ve Defin İşlemleri', 1, N'Gömme izin belgesi',
     N'Belgeyi kimin vereceği ölümün gerçekleştiği yere göre değişir:|- Resmî sağlık kurumunda: belgeyi kurum düzenler ve onaylar.|- Özel sağlık kuruluşunda: tedavi eden hekim düzenler, belgenin ayrıca onaylanması gerekir.|- Sağlık kurumu dışında: aile hekimi veya varsa belediye hekimi verir.')
) AS v (Guide, [Order], Title, Body)
JOIN @new n ON n.Title = v.Guide;

COMMIT;
