CREATE OR ALTER TRIGGER dbo.trg_PHIEN_CHOI_RB6_TuPhieuDatBan
ON dbo.PHIEN_CHOI
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted WHERE MaDatBan IS NOT NULL) RETURN;

    -- Phiên mới, hoặc phiên vừa đổi sang phiếu khác
    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d      ON d.MaPhien = i.MaPhien
               JOIN dbo.PHIEU_DAT_BAN AS p ON p.MaDatBan = i.MaDatBan
               WHERE (d.MaPhien IS NULL OR ISNULL(d.MaDatBan, -1) <> i.MaDatBan)
                 AND p.TrangThai <> N'Đã xác nhận')
        THROW 50306, N'RB6 (PHIEN_CHOI.MaDatBan): Chỉ mở phiên từ phiếu đặt bàn đã xác nhận; phiếu chờ xác nhận, đã hủy, không đến hoặc đã chuyển thành phiên thì không dùng được.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.PHIEU_DAT_BAN AS p ON p.MaDatBan = i.MaDatBan
               WHERE i.MaKH IS NULL OR i.MaKH <> p.MaKH)
        THROW 50307, N'RB6 (PHIEN_CHOI.MaKH): Phiên mở từ phiếu đặt bàn phải thuộc đúng khách hàng của phiếu.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN deleted AS d              ON d.MaPhien = i.MaPhien
               JOIN dbo.DOAN_SU_DUNG_BAN AS o ON o.MaPhien = i.MaPhien
               WHERE ISNULL(d.MaDatBan, -1) <> i.MaDatBan
                 AND NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS o2
                                 WHERE o2.MaPhien = o.MaPhien AND o2.GioBatDauDung < o.GioBatDauDung)
                 AND NOT EXISTS (SELECT 1 FROM dbo.GIU_BAN AS g
                                 WHERE g.MaDatBan = i.MaDatBan AND g.MaBan = o.MaBan))
        THROW 50308, N'RB6 (PHIEN_CHOI.MaDatBan): Đoạn sử dụng bàn đầu tiên của phiên phải dùng một bàn mà phiếu đặt bàn mới giữ.', 1;

    UPDATE p
    SET p.TrangThai = N'Đã chuyển thành phiên'
    FROM dbo.PHIEU_DAT_BAN AS p
    JOIN inserted AS i ON i.MaDatBan = p.MaDatBan
    WHERE p.TrangThai = N'Đã xác nhận';
END;
GO
