CREATE OR ALTER TRIGGER dbo.trg_PHIEN_CHOI_RB14_KhoaPhienDaTra
ON dbo.PHIEN_CHOI
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN deleted AS d         ON d.MaPhien = i.MaPhien
               LEFT JOIN dbo.HOA_DON AS hd ON hd.MaPhien = i.MaPhien
               WHERE (d.TrangThai = N'Đã thanh toán'
                      AND (i.TrangThai <> N'Đã thanh toán'
                           OR EXISTS (SELECT d.GioBatDau, d.GioKetThuc, d.MaKH, d.TongThoiGianChoi
                                      EXCEPT
                                      SELECT i.GioBatDau, i.GioKetThuc, i.MaKH, i.TongThoiGianChoi)))
                  OR (hd.TrangThaiThanhToan = N'Đã thanh toán' AND i.TrangThai <> N'Đã thanh toán')
                  OR (i.TrangThai = N'Đã thanh toán'
                      AND (hd.MaHoaDon IS NULL OR hd.TrangThaiThanhToan <> N'Đã thanh toán')))
        THROW 50547, N'RB14 (PHIEN_CHOI.TrangThai): Phiên đã thanh toán không được sửa, và trạng thái Đã thanh toán của phiên phải khớp với hóa đơn.', 1;
END;
GO
