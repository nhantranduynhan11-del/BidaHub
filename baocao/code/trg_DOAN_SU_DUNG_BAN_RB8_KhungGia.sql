CREATE OR ALTER TRIGGER dbo.trg_DOAN_SU_DUNG_BAN_RB8_KhungGia
ON dbo.DOAN_SU_DUNG_BAN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d ON d.MaPhien = i.MaPhien AND d.SoThuTuDoan = i.SoThuTuDoan
               JOIN dbo.BAN AS b      ON b.MaBan = i.MaBan
               WHERE d.MaPhien IS NULL AND b.MaLoaiBan <> i.MaLoaiBan)
        THROW 50481, N'RB8 (DOAN_SU_DUNG_BAN.MaLoaiBan): Khung giá của đoạn phải thuộc đúng loại của bàn được sử dụng.', 1;

    -- 1900-01-01 là Thứ Hai: ThuTrongTuan 0-4 là Thứ Hai - Thứ Sáu, 5-6 là Thứ Bảy, Chủ nhật (không phụ thuộc DATEFIRST)
    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d   ON d.MaPhien = i.MaPhien AND d.SoThuTuDoan = i.SoThuTuDoan
               JOIN dbo.KHUNG_GIA AS k  ON k.MaLoaiBan = i.MaLoaiBan AND k.SoThuTuKhung = i.SoThuTuKhung
               CROSS APPLY (SELECT DATEDIFF(DAY, '19000101', CAST(i.GioBatDauDung AS DATE)) % 7 AS ThuTrongTuan) AS t
               WHERE d.MaPhien IS NULL
                 AND (CAST(i.GioBatDauDung AS TIME(0)) < k.GioBatDau
                      OR CAST(i.GioBatDauDung AS TIME(0)) >= k.GioKetThuc
                      OR (k.LoaiNgayApDung = N'Ngày thường' AND t.ThuTrongTuan >= 5)
                      OR (k.LoaiNgayApDung = N'Cuối tuần' AND t.ThuTrongTuan < 5)))
        THROW 50482, N'RB8 (DOAN_SU_DUNG_BAN.SoThuTuKhung): Khung giá phải chứa thời điểm bắt đầu đoạn và đúng loại ngày áp dụng.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.KHUNG_GIA AS k ON k.MaLoaiBan = i.MaLoaiBan AND k.SoThuTuKhung = i.SoThuTuKhung
               WHERE i.GioKetThucDung IS NOT NULL
                 AND (CAST(i.GioKetThucDung AS DATE) <> CAST(i.GioBatDauDung AS DATE)
                      OR CAST(i.GioKetThucDung AS TIME(0)) > k.GioKetThuc))
        THROW 50483, N'RB8 (DOAN_SU_DUNG_BAN.GioKetThucDung): Đoạn không được đi qua thời điểm đổi khung giá; hãy kết thúc đoạn và mở đoạn mới.', 1;
END;
GO
