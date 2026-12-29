-- ornek-veri.sql ile eklenen bütün örnek kayıtları siler; başka kayda dokunmaz.
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

-- Yalnızca örnek eczanelerden oluşan nöbet günleri
DELETE d FROM DutyDays d
WHERE EXISTS (SELECT 1 FROM DutyDayPharmacies p WHERE p.DutyDayDate = d.Date)
  AND NOT EXISTS (SELECT 1 FROM DutyDayPharmacies p WHERE p.DutyDayDate = d.Date
                  AND CONVERT(char(36), p.PharmaciesId) NOT LIKE '0A9E2000-%');
DELETE FROM Pharmacies WHERE CONVERT(char(36), Id) LIKE '0A9E2000-%';
DELETE FROM BusRoutes WHERE CONVERT(char(36), Id) LIKE '0A9E2000-%';
DELETE FROM Events WHERE CONVERT(char(36), Id) LIKE '0A9E2000-%';
DELETE FROM Obituaries WHERE CONVERT(char(36), Id) LIKE '0A9E2000-%';

COMMIT;
PRINT N'Örnek kayıtlar silindi.';
