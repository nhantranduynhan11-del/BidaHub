CREATE OR ALTER PROCEDURE dbo.sp_ChiTietBanTheoKhungGio
    @MaLoaiBan  INT,
    @GioBatDau  DATETIME2(0),
    @GioKetThuc DATETIME2(0)
AS
BEGIN
    SET NOCOUNT ON;

    IF @GioBatDau IS NULL OR @GioKetThuc IS NULL OR @GioKetThuc <= @GioBatDau
        THROW 50310, N'Thời gian tra cứu không hợp lệ: giờ kết thúc phải sau giờ bắt đầu.', 1;

    IF @MaLoaiBan IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.LOAI_BAN WHERE MaLoaiBan = @MaLoaiBan)
        THROW 50311, N'Không tìm thấy loại bàn cần tra cứu.', 1;

    SELECT b.MaBan,
           b.TenBan,
           kv.TenKhuVuc,
           b.SucChuaDeXuat,
           b.TrangThai AS TrangThaiHienTai,
           CASE
               WHEN b.TrangThai IN (N'Đang bảo trì', N'Ngưng sử dụng') THEN 0
               WHEN EXISTS (
                   SELECT 1
                   FROM dbo.DOAN_SU_DUNG_BAN AS d
                   WHERE d.MaBan = b.MaBan
                     AND d.GioBatDauDung < @GioKetThuc
                     AND @GioBatDau < ISNULL(d.GioKetThucDung, CAST('9999-12-31 23:59:59' AS DATETIME2(0)))
               ) THEN 0
               WHEN EXISTS (
                   SELECT 1
                   FROM dbo.GIU_BAN AS g
                   JOIN dbo.PHIEU_DAT_BAN AS p ON p.MaDatBan = g.MaDatBan
                   WHERE g.MaBan = b.MaBan
                     AND p.TrangThai = N'Đã xác nhận'
                     AND p.GioBatDauDuKien < @GioKetThuc
                     AND @GioBatDau < p.GioKetThucDuKien
               ) THEN 0
               ELSE 1
           END AS KhaDungTrongKhung,
           CASE
               WHEN b.TrangThai IN (N'Đang bảo trì', N'Ngưng sử dụng') THEN b.TrangThai
               WHEN EXISTS (
                   SELECT 1
                   FROM dbo.DOAN_SU_DUNG_BAN AS d
                   WHERE d.MaBan = b.MaBan
                     AND d.GioBatDauDung < @GioKetThuc
                     AND @GioBatDau < ISNULL(d.GioKetThucDung, CAST('9999-12-31 23:59:59' AS DATETIME2(0)))
               ) THEN N'Trùng lịch phiên chơi'
               WHEN EXISTS (
                   SELECT 1
                   FROM dbo.GIU_BAN AS g
                   JOIN dbo.PHIEU_DAT_BAN AS p ON p.MaDatBan = g.MaDatBan
                   WHERE g.MaBan = b.MaBan
                     AND p.TrangThai = N'Đã xác nhận'
                     AND p.GioBatDauDuKien < @GioKetThuc
                     AND @GioBatDau < p.GioKetThucDuKien
               ) THEN N'Đã có phiếu đặt xác nhận'
               ELSE N'Còn trống'
           END AS LyDoBan
    FROM dbo.BAN AS b
    JOIN dbo.KHU_VUC AS kv ON kv.MaKhuVuc = b.MaKhuVuc
    WHERE b.MaLoaiBan = @MaLoaiBan
    ORDER BY b.MaBan;
END;
GO
