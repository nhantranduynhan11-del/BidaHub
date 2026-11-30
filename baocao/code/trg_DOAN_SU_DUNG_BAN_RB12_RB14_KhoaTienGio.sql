CREATE OR ALTER TRIGGER dbo.trg_DOAN_SU_DUNG_BAN_RB12_RB14_KhoaTienGio
ON dbo.DOAN_SU_DUNG_BAN
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Các phiên có đoạn bị xóa, bị đổi khóa, hoặc bị sửa cột dùng để tính tiền giờ
    DECLARE @PhienBiSua TABLE (MaPhien INT PRIMARY KEY);
    INSERT INTO @PhienBiSua (MaPhien)
    SELECT d.MaPhien
    FROM deleted AS d
    LEFT JOIN inserted AS i ON i.MaPhien = d.MaPhien AND i.SoThuTuDoan = d.SoThuTuDoan
    WHERE i.MaPhien IS NULL
       OR EXISTS (SELECT d.TienGio, d.ThoiLuong, d.DonGiaApDung, d.GioBatDauDung, d.GioKetThucDung,
                         d.MaBan, d.MaLoaiBan, d.SoThuTuKhung
                  EXCEPT
                  SELECT i.TienGio, i.ThoiLuong, i.DonGiaApDung, i.GioBatDauDung, i.GioKetThucDung,
                         i.MaBan, i.MaLoaiBan, i.SoThuTuKhung)
    UNION
    SELECT i.MaPhien
    FROM inserted AS i
    LEFT JOIN deleted AS d ON d.MaPhien = i.MaPhien AND d.SoThuTuDoan = i.SoThuTuDoan
    WHERE d.MaPhien IS NULL;

    IF EXISTS (SELECT 1
               FROM @PhienBiSua AS p
               JOIN dbo.HOA_DON AS hd ON hd.MaPhien = p.MaPhien
               WHERE hd.TrangThaiThanhToan = N'Đã thanh toán')
        THROW 50545, N'RB14 (DOAN_SU_DUNG_BAN): Phiên đã thanh toán, không được sửa hoặc xóa dữ liệu tính tiền giờ.', 1;

    IF EXISTS (SELECT 1 FROM @PhienBiSua AS p JOIN dbo.HOA_DON AS hd ON hd.MaPhien = p.MaPhien)
        THROW 50527, N'RB12 (DOAN_SU_DUNG_BAN): Phiên đã lập hóa đơn, không được sửa hoặc xóa dữ liệu tính tiền giờ.', 1;
END;
GO
