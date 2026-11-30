CREATE OR ALTER TRIGGER dbo.trg_DOAN_SU_DUNG_BAN_RB6_DoanDauTien
ON dbo.DOAN_SU_DUNG_BAN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.PHIEN_CHOI AS pc ON pc.MaPhien = i.MaPhien
               WHERE pc.MaDatBan IS NOT NULL
                 AND NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS o
                                 WHERE o.MaPhien = i.MaPhien AND o.GioBatDauDung < i.GioBatDauDung)
                 AND NOT EXISTS (SELECT 1 FROM dbo.GIU_BAN AS g
                                 WHERE g.MaDatBan = pc.MaDatBan AND g.MaBan = i.MaBan))
        THROW 50308, N'RB6 (DOAN_SU_DUNG_BAN.MaBan): Đoạn sử dụng bàn đầu tiên của phiên mở từ phiếu đặt bàn phải dùng một trong các bàn phiếu đã giữ.', 1;
END;
GO
