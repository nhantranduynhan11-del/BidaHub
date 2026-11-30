CREATE OR ALTER TRIGGER dbo.trg_GIU_BAN_RB5_ThemSuaBanGiu
ON dbo.GIU_BAN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.PHIEU_DAT_BAN AS p ON p.MaDatBan = i.MaDatBan
               JOIN dbo.BAN AS b           ON b.MaBan = i.MaBan
               WHERE p.TrangThai IN (N'Chờ xác nhận', N'Đã xác nhận')
                 AND b.TrangThai IN (N'Đang bảo trì', N'Ngưng sử dụng'))
        THROW 50304, N'RB5 (GIU_BAN.MaBan): Không được giữ bàn đang bảo trì hoặc ngưng sử dụng.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.PHIEU_DAT_BAN AS p1 ON p1.MaDatBan = i.MaDatBan
               JOIN dbo.GIU_BAN AS g2       ON g2.MaBan = i.MaBan AND g2.MaDatBan <> i.MaDatBan
               JOIN dbo.PHIEU_DAT_BAN AS p2 ON p2.MaDatBan = g2.MaDatBan
               WHERE p1.TrangThai = N'Đã xác nhận'
                 AND p2.TrangThai = N'Đã xác nhận'
                 AND p1.GioBatDauDuKien < p2.GioKetThucDuKien
                 AND p2.GioBatDauDuKien < p1.GioKetThucDuKien)
        THROW 50305, N'RB5 (GIU_BAN.MaBan): Một bàn không được giữ cho hai phiếu đã xác nhận có khoảng giờ dự kiến chồng nhau.', 1;
END;
GO
