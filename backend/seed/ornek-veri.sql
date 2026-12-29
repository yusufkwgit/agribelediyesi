-- SUNUM İÇİN ÖRNEK KAYITLAR. Gerçek değildir, eczaneler dışında adlarında "ÖRNEK" yazar
-- ve yayındadır.
-- Canlı veritabanında ÇALIŞTIRILMAZ. Silmek için: ornek-veri-sil.sql
--
-- Tarihler çalıştırıldığı güne göredir ve ilanlar birkaç günde listeden düşer. Sunum
-- sabahı önce ornek-veri-sil.sql, sonra bu dosya yeniden çalıştırılır.
SET NOCOUNT ON;
SET XACT_ABORT ON;

IF EXISTS (SELECT 1 FROM BusRoutes WHERE Id = '0A9E2000-0000-4000-8000-000000000101')
BEGIN
    PRINT N'Örnek kayıtlar zaten var. Tarihleri yenilemek için önce ornek-veri-sil.sql çalıştırın.';
    RETURN;
END;

BEGIN TRANSACTION;

DECLARE @now datetime2 = SYSUTCDATETIME();
DECLARE @today date = DATEADD(hour, 3, @now); -- Türkiye
DECLARE @midnight datetime2 = DATEADD(hour, -3, CONVERT(datetime2, @today)); -- UTC

-- Otobüs hatları
DECLARE @route1 uniqueidentifier = '0A9E2000-0000-4000-8000-000000000101';
DECLARE @route2 uniqueidentifier = '0A9E2000-0000-4000-8000-000000000102';

INSERT INTO BusRoutes (Id, Code, Name, StartPoint, EndPoint, Description, IsActive, SortOrder) VALUES
    (@route1, N'Ö1', N'ÖRNEK Hat 1', N'Örnek Durak A', N'Örnek Durak D',
     N'Sunum için örnek kayıttır; duraklar ve saatler gerçek değildir.', 1, 1),
    (@route2, N'Ö2', N'ÖRNEK Hat 2', N'Örnek Durak E', N'Örnek Durak G',
     N'Sunum için örnek kayıttır; duraklar ve saatler gerçek değildir.', 1, 2);

INSERT INTO BusStops (Id, BusRouteId, Direction, [Order], Name)
SELECT NEWID(), v.RouteId, v.Direction, v.[Order], v.Name
FROM (VALUES
    (@route1, 'Gidis', 1, N'Örnek Durak A'), (@route1, 'Gidis', 2, N'Örnek Durak B'),
    (@route1, 'Gidis', 3, N'Örnek Durak C'), (@route1, 'Gidis', 4, N'Örnek Durak D'),
    (@route1, 'Donus', 1, N'Örnek Durak D'), (@route1, 'Donus', 2, N'Örnek Durak C'),
    (@route1, 'Donus', 3, N'Örnek Durak B'), (@route1, 'Donus', 4, N'Örnek Durak A'),
    (@route2, 'Gidis', 1, N'Örnek Durak E'), (@route2, 'Gidis', 2, N'Örnek Durak F'),
    (@route2, 'Gidis', 3, N'Örnek Durak G'),
    (@route2, 'Donus', 1, N'Örnek Durak G'), (@route2, 'Donus', 2, N'Örnek Durak F'),
    (@route2, 'Donus', 3, N'Örnek Durak E')
) AS v (RouteId, Direction, [Order], Name);

-- Hafta içi 07.00-21.00 saat başı, hafta sonu iki saatte bir; dönüş yarım saat sonra
INSERT INTO BusSchedules (BusRouteId, Direction, DayType, DepartsAt)
SELECT r.Id, y.Direction, g.DayType, TIMEFROMPARTS(h.Hour, y.Minute, 0, 0, 0)
FROM (VALUES (@route1), (@route2)) AS r (Id)
CROSS JOIN (VALUES ('Gidis', 0), ('Donus', 30)) AS y (Direction, Minute)
CROSS JOIN (VALUES ('HaftaIci', 1), ('Cumartesi', 2), ('Pazar', 2)) AS g (DayType, Step)
CROSS JOIN (VALUES (7),(8),(9),(10),(11),(12),(13),(14),(15),(16),(17),(18),(19),(20),(21)) AS h (Hour)
WHERE (h.Hour - 7) % g.Step = 0;

-- Nöbetçi eczaneler: dün dahil 16 gün. Nöbeti girilmiş güne dokunulmaz.
-- Arama ve yol tarifi denenebilsin diye eczaneler gerçektir (basındaki nöbet listeleri,
-- 29.12.2026) ama NÖBETLERİ GERÇEK DEĞİLDİR.
INSERT INTO Pharmacies (Id, Name, District, Phone, Address) VALUES
    ('0A9E2000-0000-4000-8000-000000000211', N'Harun Eczanesi', 'Merkez', '0472 215 25 83',
     N'Yavuz Mahallesi, 403. Sokak No:13/A, Merkez / Ağrı'),
    ('0A9E2000-0000-4000-8000-000000000212', N'Dilan Eczanesi', 'Diyadin', '0472 511 28 28',
     N'İsa Ağa Mahallesi, İnönü Caddesi No:36, Diyadin / Ağrı'),
    ('0A9E2000-0000-4000-8000-000000000213', N'Sağlık Eczanesi', 'Dogubayazit', '0472 312 45 00',
     N'Çiftepınar Mahallesi, Meryemana Caddesi, Samara Apt. No:87/D, Doğubayazıt / Ağrı'),
    ('0A9E2000-0000-4000-8000-000000000214', N'Eleşkirt Eczanesi', 'Eleskirt', '0472 711 29 16',
     N'İstiklal Mahallesi, Cumhuriyet Caddesi No:113, Eleşkirt / Ağrı'),
    ('0A9E2000-0000-4000-8000-000000000215', N'Ahmet Eczanesi', 'Hamur', '0544 564 57 48',
     N'Kümbet Mahallesi, Van Caddesi No:49/C, Hamur / Ağrı'),
    ('0A9E2000-0000-4000-8000-000000000216', N'Işık Eczanesi', 'Patnos', '0472 616 24 01',
     N'İnönü Mahallesi, Malazgirt Caddesi No:18, Patnos / Ağrı'),
    ('0A9E2000-0000-4000-8000-000000000217', N'Beyza Eczanesi', 'Taslicay', '0472 551 30 00',
     N'15 Temmuz Şehitler Mahallesi, M. Fevzi Çakmak Caddesi No:62, Taşlıçay / Ağrı'),
    ('0A9E2000-0000-4000-8000-000000000218', N'Tutak Eczanesi', 'Tutak', '0472 411 26 98',
     N'Cumhuriyet Caddesi No:10/A, Tutak / Ağrı');

DECLARE @days TABLE (Date date);
INSERT INTO @days
SELECT DATEADD(day, n.N, @today)
FROM (VALUES (-1),(0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13),(14)) AS n (N)
WHERE NOT EXISTS (SELECT 1 FROM DutyDays d WHERE d.Date = DATEADD(day, n.N, @today));

INSERT INTO DutyDays (Date, StartsAt, EndsAt) SELECT Date, '18:00', '08:00' FROM @days;
INSERT INTO DutyDayPharmacies (DutyDayDate, PharmaciesId)
SELECT d.Date, p.Id FROM @days d
JOIN Pharmacies p ON CONVERT(char(36), p.Id) LIKE '0A9E2000-%';

-- Etkinlikler
INSERT INTO Events
    (Id, Title, Content, Category, Venue, StartsAt, EndsAt, VisibleUntil, IsPublished, CreatedAt, UpdatedAt)
SELECT v.Id, v.Title, N'Sunum için örnek kayıttır; böyle bir etkinlik yoktur.', v.Category, N'Örnek Salon',
    t.StartsAt, DATEADD(hour, 2, t.StartsAt), DATEADD(hour, 2, t.StartsAt), 1, @now, @now
FROM (VALUES
    ('0A9E2000-0000-4000-8000-000000000301', N'ÖRNEK Etkinlik: Konser', 'Concert', 7, 19),
    ('0A9E2000-0000-4000-8000-000000000302', N'ÖRNEK Etkinlik: Çocuk Tiyatrosu', 'Theatre', 10, 14),
    ('0A9E2000-0000-4000-8000-000000000303', N'ÖRNEK Etkinlik: Atölye', 'Workshop', 14, 13)
) AS v (Id, Title, Category, DayOffset, Hour)
CROSS APPLY (SELECT DATEADD(hour, v.DayOffset * 24 + v.Hour, @midnight) AS StartsAt) t;

-- Vefat ilanları: gerçek kişilerle karışmasın diye ad yazılmaz.
INSERT INTO Obituaries
    (Id, FullName, Age, Neighborhood, FuneralDate, Status, Mosque, Cemetery, CondolenceAddress,
     IsPublished, CreatedAt, UpdatedAt) VALUES
    ('0A9E2000-0000-4000-8000-000000000401', N'ÖRNEK KAYIT 1', NULL, N'Örnek Mahallesi', @today,
     'NoonPrayer', N'Örnek Camii', N'Örnek Mezarlığı', N'Örnek Taziye Evi', 1, @now, @now),
    ('0A9E2000-0000-4000-8000-000000000402', N'ÖRNEK KAYIT 2', NULL, N'Örnek Mahallesi', DATEADD(day, 1, @today),
     'AfternoonPrayer', N'Örnek Camii', N'Örnek Mezarlığı', NULL, 1, @now, @now);

COMMIT;
PRINT N'Örnek kayıtlar eklendi.';
