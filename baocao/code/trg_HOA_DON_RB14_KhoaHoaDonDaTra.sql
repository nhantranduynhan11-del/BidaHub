CREATE OR ALTER TRIGGER dbo.trg_HOA_DON_RB14_KhoaHoaDonDaTra
ON dbo.HOA_DON
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM deleted AS d
               LEFT JOIN inserted AS i ON i.MaHoaDon = d.MaHoaDon
               WHERE d.TrangThaiThanhToan = N'Đã thanh toán'
                 AND (i.MaHoaDon IS NULL
                      OR EXISTS (SELECT d.TienGioChoi, d.TienMon, d.TienGiam, d.TienGiamTheoHang, d.TienGiamKhuyenMai,
                                        d.TongPhaiTra, d.MaPhien, d.MaKM, d.ThoiDiemLap, d.TrangThaiThanhToan
                                 EXCEPT
                                 SELECT i.TienGioChoi, i.TienMon, i.TienGiam, i.TienGiamTheoHang, i.TienGiamKhuyenMai,
                                        i.TongPhaiTra, i.MaPhien, i.MaKM, i.ThoiDiemLap, i.TrangThaiThanhToan)))
        THROW 50543, N'RB14 (HOA_DON): Hóa đơn đã thanh toán, không được sửa hoặc xóa thông tin tiền.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               OUTER APPLY (SELECT COALESCE(SUM(gd.SoTien), 0) AS DaTra
                            FROM dbo.GIAO_DICH_THANH_TOAN AS gd
                            WHERE gd.MaHoaDon = i.MaHoaDon AND gd.TrangThai = N'Thành công') AS tt
               WHERE tt.DaTra > i.TongPhaiTra)
        THROW 50541, N'RB14 (HOA_DON.TongPhaiTra): Tổng phải trả mới nhỏ hơn số tiền đã thanh toán thành công.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               OUTER APPLY (SELECT COALESCE(SUM(gd.SoTien), 0) AS DaTra
                            FROM dbo.GIAO_DICH_THANH_TOAN AS gd
                            WHERE gd.MaHoaDon = i.MaHoaDon AND gd.TrangThai = N'Thành công') AS tt
               WHERE i.TrangThaiThanhToan = N'Đã thanh toán' AND tt.DaTra <> i.TongPhaiTra)
        THROW 50544, N'RB14 (HOA_DON.TrangThaiThanhToan): Chưa thanh toán đủ, không được đánh dấu Đã thanh toán.', 1;
END;
GO
