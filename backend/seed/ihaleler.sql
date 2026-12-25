-- Belediye sitesindeki "İhale İlanları" listesinin ilk sayfasından alınan 10 ilan
-- (21 Aralık 2026). AddTenders migration'ından sonra çalıştırılır.
--
-- Yeniden çalıştırılabilir: bağlantısı kayıtlı olan ilan atlanır. Panelden silinmiş
-- bir ilan ise yeniden eklenir.
-- Yayın tarihleri UTC'dir (sitedeki Türkiye saatinden 3 saat geri).
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @now datetime2 = SYSUTCDATETIME();

INSERT INTO Tenders
    (Id, Title, Summary, Number, TenderAt, OfficialUrl, IsPublished, PublishedAt, CreatedAt, UpdatedAt)
SELECT NEWID(), v.Title, v.Summary, v.Number, NULL, v.OfficialUrl, 1, v.PublishedAt, @now, @now
FROM (VALUES
    (N'Otogar içindeki 36 adet işyerinin kira ilanı',
     N'Fırat Mahallesi Çevre Yolu Bulvarı No:149''daki otogarda bulunan 36 işyeri (büfe, yazıhane, kahvehane, emanethane, lokanta, WC), Leylekpınar ve Alpaslan mahallelerindeki birer WC ile Hayvan Borsası''ndaki 4 ahır, 2886 sayılı Devlet İhale Kanunu''nun 45. maddesine göre açık teklif usulüyle 3 yıllığına ayrı ayrı kiraya verilecektir.',
     NULL,
     N'https://www.agri.bel.tr/ihale/belediyemize-tahsisli-olan-agri-ili-merkez-ilcesi-sucatagi-koyu-908-numarali-parsel-uzerinde-bulunan-firat-mahallesi-cevre-yolu-bulvari-no149-adresindeki-otogarin-icindeki-36-otuzalti-adet-isyerinin-kira-ilani/52/',
     '2026-08-28T05:48:00'),
    (N'Leylekpınar Mahallesi 80 ada ve 847 ada parselleri (3194 sayılı İmar Kanunu 18. madde)',
     NULL,
     N'E-62589961-754-51229',
     N'https://www.agri.bel.tr/ihale/agri-ili-merkez-ilcesi-leylekpinar-mahallesi-agri-ili-merkez-ilcesi-leylekpinar-mahallesi-80-ada-7-8-10-11-12-13-14-15-16-17-18-1920-21-22-ve-30-31-32-ve-33-numarali-parseller-ile-847-ada-1-2-3-4-56-7-ve-8-numarali-parseller-3194-sayili-imar-kanunun-18mad/49/',
     '2026-08-03T12:58:00'),
    (N'Leylekpınar Mahallesi 845 ada 11 ve 12 numaralı parseller (3194 sayılı İmar Kanunu 18. madde)',
     NULL,
     N'E-62589961-754-51231',
     N'https://www.agri.bel.tr/ihale/agri-ili-merkez-ilcesi-agri-ili-merkez-ilcesi-leylekpinar-mahallesi-agri-ili-merkez-ilcesi-leylekpinar-mahallesi-845-ada-11-ve-12-3194-sayili-imar-kanunun-18maddesi-uyarinca-duzenleme-sahasina-alinmis-olup-24072026-tarih-ve-148-sayili-encumen-karari-ile-a/46/',
     '2026-08-03T12:58:00'),
    (N'Taksi Durağı ve Büfe',
     NULL,
     NULL,
     N'https://www.agri.bel.tr/ihale/taksi-duragi-ve-bufe/5/',
     '2018-02-15T07:00:00'),
    (N'Ağrı Park Mimari Mühendislik ve Alt Yapı Uygulama Projeleri',
     NULL,
     NULL,
     N'https://www.agri.bel.tr/ihale/agri-park-mimari-muhendislik-ve-alt-yapi-uygulama-projeleri/11/',
     '2018-02-05T21:00:00'),
    (N'Taşlıçay Deresi Karayolları Mevkii Dere Islahı Yapım Projesi İşi',
     NULL,
     NULL,
     N'https://www.agri.bel.tr/ihale/taslicay-deresi-karayollari-mevkii-dere-islahi-yapim-projesi-isi/8/',
     '2018-01-31T21:00:00'),
    (N'Hanibaba Caddesi Altgeçit ve Üst Meydan Uygulama Projelerinin Hazırlanması Hizmet Alım İşi',
     NULL,
     NULL,
     N'https://www.agri.bel.tr/ihale/hanibaba-caddesi-altgecit-ve-ust-meydan-uygulama-projelerinin-hazirlanmasi-hizmet-alim-isi/9/',
     '2018-01-30T21:00:00'),
    (N'Ağrı Belediye Hizmet Binası ve Yeraltı Otoparkı Uygulama Projelerinin Hazırlanması',
     NULL,
     NULL,
     N'https://www.agri.bel.tr/ihale/agri-belediye-hizmet-binasi-ve-yeralti-otoparki-uygulama-projelerinin-hazirlanmasi/10/',
     '2018-01-30T21:00:00'),
    (N'Peyzaj Uygulama Projelerinin Hazırlatılması İşi',
     NULL,
     NULL,
     N'https://www.agri.bel.tr/ihale/peyzaj-uygulama-projelerinin-hazirlatilmasi-isi/7/',
     '2018-01-24T21:00:00'),
    (N'70 Ton Kömür',
     NULL,
     NULL,
     N'https://www.agri.bel.tr/ihale/70-ton-komur/6/',
     '2018-01-24T12:47:00')
) AS v (Title, Summary, Number, OfficialUrl, PublishedAt)
WHERE NOT EXISTS (SELECT 1 FROM Tenders t WHERE t.OfficialUrl = v.OfficialUrl);

PRINT CONCAT(@@ROWCOUNT, N' ilan eklendi.');
