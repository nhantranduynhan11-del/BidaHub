CREATE OR ALTER TRIGGER dbo.trg_DOAN_SU_DUNG_BAN_RB12_ChanThemSauHoaDon
ON dbo.DOAN_SU_DUNG_BAN
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM inserted AS i JOIN dbo.HOA_DON AS hd ON hd.MaPhien = i.MaPhien)
        THROW 50523, N'RB12 (DOAN_SU_DUNG_BAN.MaPhien): Phiên đã có hóa đơn, không được thêm đoạn sử dụng bàn.', 1;
END;
GO
