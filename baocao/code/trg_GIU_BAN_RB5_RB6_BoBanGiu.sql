CREATE OR ALTER TRIGGER dbo.trg_GIU_BAN_RB5_RB6_BoBanGiu
ON dbo.GIU_BAN
AFTER DELETE, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM deleted AS d
               JOIN dbo.PHIEU_DAT_BAN AS p ON p.MaDatBan = d.MaDatBan
               WHERE p.TrangThai = N'Đã xác nhận'
                 AND NOT EXISTS (SELECT 1 FROM dbo.GIU_BAN AS g WHERE g.MaDatBan = p.MaDatBan))
        THROW 50303, N'RB5 (GIU_BAN.MaBan): Không được bỏ bàn giữ cuối cùng của phiếu đặt bàn đã xác nhận.', 1;

    -- Đoạn đầu tiên của phiên = đoạn không có đoạn nào khác cùng phiên bắt đầu sớm hơn
    IF EXISTS (SELECT 1
               FROM deleted AS d
               JOIN dbo.PHIEN_CHOI AS pc      ON pc.MaDatBan = d.MaDatBan
               JOIN dbo.DOAN_SU_DUNG_BAN AS o ON o.MaPhien = pc.MaPhien AND o.MaBan = d.MaBan
               WHERE NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS o2
                                 WHERE o2.MaPhien = o.MaPhien AND o2.GioBatDauDung < o.GioBatDauDung)
                 AND NOT EXISTS (SELECT 1 FROM dbo.GIU_BAN AS g
                                 WHERE g.MaDatBan = d.MaDatBan AND g.MaBan = d.MaBan))
        THROW 50309, N'RB6 (GIU_BAN.MaBan): Không được bỏ bàn giữ mà đoạn sử dụng bàn đầu tiên của phiên mở từ phiếu này đang dùng.', 1;
END;
GO
