CREATE OR ALTER TRIGGER dbo.trg_PHIEU_DAT_BAN_RB5_RB6_KiemTraPhieu
ON dbo.PHIEU_DAT_BAN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM dbo.PHIEU_DAT_BAN AS p
               WHERE p.TrangThai = N'Chờ xác nhận'
                 AND p.MaKH IN (SELECT MaKH FROM inserted WHERE TrangThai = N'Chờ xác nhận')
               GROUP BY p.MaKH
               HAVING COUNT(*) > 3)
        THROW 50302, N'RB5 (PHIEU_DAT_BAN.TrangThai): Mỗi khách hàng chỉ được có tối đa 3 phiếu đặt bàn đang chờ xác nhận.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               WHERE i.TrangThai = N'Đã xác nhận'
                 AND NOT EXISTS (SELECT 1 FROM dbo.GIU_BAN AS g WHERE g.MaDatBan = i.MaDatBan))
        THROW 50303, N'RB5 (PHIEU_DAT_BAN.TrangThai): Phiếu đặt bàn đã xác nhận phải giữ ít nhất một bàn.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.GIU_BAN AS g ON g.MaDatBan = i.MaDatBan
               JOIN dbo.BAN AS b     ON b.MaBan = g.MaBan
               WHERE i.TrangThai = N'Đã xác nhận'
                 AND b.TrangThai IN (N'Đang bảo trì', N'Ngưng sử dụng'))
        THROW 50304, N'RB5 (GIU_BAN.MaBan): Phiếu đặt bàn đã xác nhận không được giữ bàn đang bảo trì hoặc ngưng sử dụng.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.GIU_BAN AS g1       ON g1.MaDatBan = i.MaDatBan
               JOIN dbo.GIU_BAN AS g2       ON g2.MaBan = g1.MaBan AND g2.MaDatBan <> i.MaDatBan
               JOIN dbo.PHIEU_DAT_BAN AS p2 ON p2.MaDatBan = g2.MaDatBan
               WHERE i.TrangThai = N'Đã xác nhận'
                 AND p2.TrangThai = N'Đã xác nhận'
                 AND i.GioBatDauDuKien < p2.GioKetThucDuKien
                 AND p2.GioBatDauDuKien < i.GioKetThucDuKien)
        THROW 50305, N'RB5 (GIU_BAN.MaBan): Một bàn không được giữ cho hai phiếu đã xác nhận có khoảng giờ dự kiến chồng nhau.', 1;

    IF UPDATE(MaKH)
       AND EXISTS (SELECT 1
                   FROM inserted AS i
                   JOIN dbo.PHIEN_CHOI AS pc ON pc.MaDatBan = i.MaDatBan
                   WHERE pc.MaKH IS NULL OR pc.MaKH <> i.MaKH)
        THROW 50307, N'RB6 (PHIEU_DAT_BAN.MaKH): Phiếu đặt bàn đã mở phiên không được đổi sang khách hàng khác.', 1;
END;
GO
