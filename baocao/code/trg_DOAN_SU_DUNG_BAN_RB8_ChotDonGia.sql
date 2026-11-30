CREATE OR ALTER TRIGGER dbo.trg_DOAN_SU_DUNG_BAN_RB8_ChotDonGia
ON dbo.DOAN_SU_DUNG_BAN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Dòng cũ biến mất (đổi khóa) hoặc đổi cột khác ngoài GioKetThucDung
    IF EXISTS (SELECT 1
               FROM deleted AS d
               LEFT JOIN inserted AS i ON i.MaPhien = d.MaPhien AND i.SoThuTuDoan = d.SoThuTuDoan
               WHERE i.MaPhien IS NULL
                  OR EXISTS (SELECT d.GioBatDauDung, d.DonGiaApDung, d.MaBan, d.MaLoaiBan, d.SoThuTuKhung
                             EXCEPT
                             SELECT i.GioBatDauDung, i.DonGiaApDung, i.MaBan, i.MaLoaiBan, i.SoThuTuKhung))
        THROW 50485, N'RB8 (DOAN_SU_DUNG_BAN.DonGiaApDung): Đoạn đã ghi chỉ được cập nhật giờ kết thúc; đơn giá áp dụng đã được chốt.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d  ON d.MaPhien = i.MaPhien AND d.SoThuTuDoan = i.SoThuTuDoan
               JOIN dbo.KHUNG_GIA AS k ON k.MaLoaiBan = i.MaLoaiBan AND k.SoThuTuKhung = i.SoThuTuKhung
               WHERE d.MaPhien IS NULL AND i.DonGiaApDung <> k.DonGiaMoiGio)
        THROW 50484, N'RB8 (DOAN_SU_DUNG_BAN.DonGiaApDung): Đơn giá áp dụng phải bằng đơn giá mỗi giờ của khung giá.', 1;
END;
GO
