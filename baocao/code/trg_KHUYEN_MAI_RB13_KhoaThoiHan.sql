CREATE OR ALTER TRIGGER dbo.trg_KHUYEN_MAI_RB13_KhoaThoiHan
ON dbo.KHUYEN_MAI
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT (UPDATE(NgayBatDau) OR UPDATE(NgayKetThuc)) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS km
               JOIN dbo.HOA_DON AS hd ON hd.MaKM = km.MaKM
               WHERE CAST(hd.ThoiDiemLap AS DATE) < km.NgayBatDau
                  OR CAST(hd.ThoiDiemLap AS DATE) > km.NgayKetThuc)
        THROW 50532, N'RB13 (KHUYEN_MAI.NgayKetThuc): Thời hạn mới của khuyến mãi không còn chứa ngày lập của các hóa đơn đã áp dụng.', 1;
END;
GO
