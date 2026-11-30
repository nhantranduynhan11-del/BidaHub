CREATE OR ALTER TRIGGER dbo.trg_GIAO_DICH_THANH_TOAN_RB14_ThanhToan
ON dbo.GIAO_DICH_THANH_TOAN
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM (SELECT MaHoaDon FROM deleted UNION SELECT MaHoaDon FROM inserted) AS x
               JOIN dbo.HOA_DON AS hd ON hd.MaHoaDon = x.MaHoaDon
               WHERE hd.TrangThaiThanhToan = N'Đã thanh toán')
        THROW 50542, N'RB14 (GIAO_DICH_THANH_TOAN.MaHoaDon): Hóa đơn đã thanh toán, không được thêm, sửa hoặc xóa giao dịch.', 1;

    DECLARE @HoaDonBiAnhHuong TABLE (MaHoaDon INT PRIMARY KEY);
    INSERT INTO @HoaDonBiAnhHuong (MaHoaDon)
    SELECT MaHoaDon FROM inserted
    UNION
    SELECT MaHoaDon FROM deleted;

    IF EXISTS (SELECT 1
               FROM dbo.HOA_DON AS hd WITH (UPDLOCK, HOLDLOCK)
               JOIN @HoaDonBiAnhHuong AS a ON a.MaHoaDon = hd.MaHoaDon
               OUTER APPLY (SELECT COALESCE(SUM(gd.SoTien), 0) AS DaTra
                            FROM dbo.GIAO_DICH_THANH_TOAN AS gd
                            WHERE gd.MaHoaDon = hd.MaHoaDon AND gd.TrangThai = N'Thành công') AS tt
               WHERE tt.DaTra > hd.TongPhaiTra)
        THROW 50541, N'RB14 (GIAO_DICH_THANH_TOAN.SoTien): Tổng các giao dịch thành công vượt quá tổng phải trả của hóa đơn.', 1;

    UPDATE hd
    SET hd.TrangThaiThanhToan = CASE WHEN tt.DaTra = hd.TongPhaiTra THEN N'Đã thanh toán'
                                     WHEN tt.DaTra > 0 THEN N'Thanh toán một phần'
                                     ELSE N'Chưa thanh toán' END
    FROM dbo.HOA_DON AS hd
    JOIN @HoaDonBiAnhHuong AS a ON a.MaHoaDon = hd.MaHoaDon
    OUTER APPLY (SELECT COALESCE(SUM(gd.SoTien), 0) AS DaTra
                 FROM dbo.GIAO_DICH_THANH_TOAN AS gd
                 WHERE gd.MaHoaDon = hd.MaHoaDon AND gd.TrangThai = N'Thành công') AS tt;

    UPDATE p
    SET p.TrangThai = N'Đã thanh toán'
    FROM dbo.PHIEN_CHOI AS p
    JOIN dbo.HOA_DON AS hd      ON hd.MaPhien = p.MaPhien
    JOIN @HoaDonBiAnhHuong AS a ON a.MaHoaDon = hd.MaHoaDon
    WHERE hd.TrangThaiThanhToan = N'Đã thanh toán'
      AND p.TrangThai <> N'Đã thanh toán';
END;
GO
