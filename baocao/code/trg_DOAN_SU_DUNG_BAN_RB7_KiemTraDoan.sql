CREATE OR ALTER TRIGGER dbo.trg_DOAN_SU_DUNG_BAN_RB7_KiemTraDoan
ON dbo.DOAN_SU_DUNG_BAN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d ON d.MaPhien = i.MaPhien AND d.SoThuTuDoan = i.SoThuTuDoan
               JOIN dbo.BAN AS b      ON b.MaBan = i.MaBan
               WHERE d.MaPhien IS NULL
                 AND b.TrangThai IN (N'Đang bảo trì', N'Ngưng sử dụng'))
        THROW 50471, N'RB7 (DOAN_SU_DUNG_BAN.MaBan): Không được mở đoạn sử dụng trên bàn đang bảo trì hoặc ngưng sử dụng.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.PHIEN_CHOI AS p ON p.MaPhien = i.MaPhien
               WHERE i.GioBatDauDung < p.GioBatDau
                  OR (p.GioKetThuc IS NOT NULL
                      AND (i.GioKetThucDung IS NULL OR i.GioKetThucDung > p.GioKetThuc)))
        THROW 50472, N'RB7 (DOAN_SU_DUNG_BAN.GioBatDauDung): Đoạn sử dụng bàn phải nằm trong khoảng thời gian của phiên.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.DOAN_SU_DUNG_BAN AS o ON o.MaPhien = i.MaPhien AND o.SoThuTuDoan <> i.SoThuTuDoan
               WHERE o.GioBatDauDung < ISNULL(i.GioKetThucDung, '9999-12-31')
                 AND i.GioBatDauDung < ISNULL(o.GioKetThucDung, '9999-12-31'))
        THROW 50473, N'RB7 (DOAN_SU_DUNG_BAN.GioBatDauDung): Các đoạn sử dụng bàn của cùng một phiên không được chồng giờ nhau.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.DOAN_SU_DUNG_BAN AS o ON o.MaBan = i.MaBan
                                             AND NOT (o.MaPhien = i.MaPhien AND o.SoThuTuDoan = i.SoThuTuDoan)
               WHERE o.GioBatDauDung < ISNULL(i.GioKetThucDung, '9999-12-31')
                 AND i.GioBatDauDung < ISNULL(o.GioKetThucDung, '9999-12-31'))
        THROW 50474, N'RB7 (DOAN_SU_DUNG_BAN.MaBan): Bàn đã thuộc một đoạn sử dụng khác trong khoảng giờ này.', 1;
END;
GO
