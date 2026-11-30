CREATE OR ALTER TRIGGER dbo.trg_PHIEN_CHOI_RB7_ThoiGianPhien
ON dbo.PHIEN_CHOI
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT (UPDATE(GioBatDau) OR UPDATE(GioKetThuc)) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS p
               JOIN deleted AS d              ON d.MaPhien = p.MaPhien
               JOIN dbo.DOAN_SU_DUNG_BAN AS o ON o.MaPhien = p.MaPhien
               WHERE (p.GioBatDau <> d.GioBatDau
                      OR ISNULL(p.GioKetThuc, '9999-12-31') <> ISNULL(d.GioKetThuc, '9999-12-31'))
                 AND (o.GioBatDauDung < p.GioBatDau
                      OR (p.GioKetThuc IS NOT NULL AND o.GioKetThucDung > p.GioKetThuc)))
        THROW 50475, N'RB7 (PHIEN_CHOI.GioBatDau): Giờ mới của phiên làm có đoạn sử dụng bàn nằm ngoài khoảng thời gian của phiên.', 1;
END;
GO
