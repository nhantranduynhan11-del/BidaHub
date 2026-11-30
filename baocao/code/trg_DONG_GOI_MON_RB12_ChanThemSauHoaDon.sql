CREATE OR ALTER TRIGGER dbo.trg_DONG_GOI_MON_RB12_ChanThemSauHoaDon
ON dbo.DONG_GOI_MON
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM inserted AS i JOIN dbo.HOA_DON AS hd ON hd.MaPhien = i.MaPhien)
        THROW 50524, N'RB12 (DONG_GOI_MON.MaPhien): Phiên đã có hóa đơn, không được thêm dòng gọi món.', 1;
END;
GO
