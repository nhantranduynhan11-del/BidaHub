CREATE OR ALTER TRIGGER dbo.trg_HOA_DON_RB13_KhuyenMaiHieuLuc
ON dbo.HOA_DON
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.KHUYEN_MAI AS km ON km.MaKM = i.MaKM
               WHERE CAST(i.ThoiDiemLap AS DATE) < km.NgayBatDau
                  OR CAST(i.ThoiDiemLap AS DATE) > km.NgayKetThuc)
        THROW 50531, N'RB13 (HOA_DON.MaKM): Khuyến mãi không còn hiệu lực tại ngày lập hóa đơn.', 1;
END;
GO
