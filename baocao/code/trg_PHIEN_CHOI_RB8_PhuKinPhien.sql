CREATE OR ALTER TRIGGER dbo.trg_PHIEN_CHOI_RB8_PhuKinPhien
ON dbo.PHIEN_CHOI
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @PhienKetThuc TABLE (MaPhien INT PRIMARY KEY, GioBatDau DATETIME2(0), GioKetThuc DATETIME2(0));
    INSERT INTO @PhienKetThuc (MaPhien, GioBatDau, GioKetThuc)
    SELECT p.MaPhien, p.GioBatDau, p.GioKetThuc
    FROM inserted AS p
    LEFT JOIN deleted AS d ON d.MaPhien = p.MaPhien
    WHERE p.GioKetThuc IS NOT NULL
      AND (d.MaPhien IS NULL OR d.GioKetThuc IS NULL
           OR d.GioKetThuc <> p.GioKetThuc OR d.GioBatDau <> p.GioBatDau);

    IF EXISTS (SELECT 1
               FROM @PhienKetThuc AS p
               WHERE NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS o WHERE o.MaPhien = p.MaPhien)
                  OR EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS o
                             WHERE o.MaPhien = p.MaPhien AND o.GioKetThucDung IS NULL))
        THROW 50486, N'RB8 (PHIEN_CHOI.GioKetThuc): Phiên kết thúc phải có ít nhất một đoạn sử dụng bàn và mọi đoạn đã đóng.', 1;

    IF EXISTS (SELECT 1
               FROM @PhienKetThuc AS p
               WHERE NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS o
                                 WHERE o.MaPhien = p.MaPhien AND o.GioBatDauDung = p.GioBatDau)
                  OR NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS o
                                 WHERE o.MaPhien = p.MaPhien AND o.GioKetThucDung = p.GioKetThuc)
                  OR EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS s
                             WHERE s.MaPhien = p.MaPhien AND s.GioBatDauDung <> p.GioBatDau
                               AND NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS t
                                               WHERE t.MaPhien = s.MaPhien AND t.GioKetThucDung = s.GioBatDauDung)))
        THROW 50487, N'RB8 (PHIEN_CHOI.GioKetThuc): Các đoạn sử dụng bàn phải phủ kín toàn bộ thời gian của phiên.', 1;
END;
GO
