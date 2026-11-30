CREATE OR ALTER TRIGGER dbo.trg_DONG_GOI_MON_RB12_RB14_KhoaTienMon
ON dbo.DONG_GOI_MON
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Các phiên có dòng món bị xóa, bị đổi khóa, bị sửa cột tính tiền, hoặc chuyển vào/ra trạng thái 'Đã hủy'
    DECLARE @PhienBiSua TABLE (MaPhien INT PRIMARY KEY);
    INSERT INTO @PhienBiSua (MaPhien)
    SELECT d.MaPhien
    FROM deleted AS d
    LEFT JOIN inserted AS i ON i.MaPhien = d.MaPhien AND i.SoThuTuDong = d.SoThuTuDong
    WHERE i.MaPhien IS NULL
       OR EXISTS (SELECT d.SoLuong, d.DonGiaTaiThoiDiemGoi, d.ThanhTien, d.MaMatHang,
                         CASE WHEN d.TrangThaiPhucVu = N'Đã hủy' THEN 1 ELSE 0 END
                  EXCEPT
                  SELECT i.SoLuong, i.DonGiaTaiThoiDiemGoi, i.ThanhTien, i.MaMatHang,
                         CASE WHEN i.TrangThaiPhucVu = N'Đã hủy' THEN 1 ELSE 0 END)
    UNION
    SELECT i.MaPhien
    FROM inserted AS i
    LEFT JOIN deleted AS d ON d.MaPhien = i.MaPhien AND d.SoThuTuDong = i.SoThuTuDong
    WHERE d.MaPhien IS NULL;

    IF EXISTS (SELECT 1
               FROM @PhienBiSua AS p
               JOIN dbo.HOA_DON AS hd ON hd.MaPhien = p.MaPhien
               WHERE hd.TrangThaiThanhToan = N'Đã thanh toán')
        THROW 50546, N'RB14 (DONG_GOI_MON): Hóa đơn đã thanh toán, không được sửa hoặc xóa dữ liệu tính tiền món.', 1;

    IF EXISTS (SELECT 1 FROM @PhienBiSua AS p JOIN dbo.HOA_DON AS hd ON hd.MaPhien = p.MaPhien)
        THROW 50528, N'RB12 (DONG_GOI_MON): Phiên đã lập hóa đơn, không được sửa hoặc xóa dữ liệu tính tiền món.', 1;
END;
GO
