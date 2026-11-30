CREATE OR ALTER TRIGGER dbo.trg_HOA_DON_RB13_TienGiam
ON dbo.HOA_DON
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
       AND NOT (UPDATE(TienGiamTheoHang) OR UPDATE(TienGiamKhuyenMai) OR UPDATE(TienGioChoi)
                OR UPDATE(MaPhien) OR UPDATE(MaKM) OR UPDATE(ThoiDiemLap)) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.PHIEN_CHOI AS p     ON p.MaPhien = i.MaPhien
               LEFT JOIN dbo.HOI_VIEN AS hv ON hv.MaKH = p.MaKH
               WHERE i.TienGiamTheoHang > 0
                 AND (hv.MaKH IS NULL OR hv.NgayDangKy > i.ThoiDiemLap))
        THROW 50533, N'RB13 (HOA_DON.TienGiamTheoHang): Chỉ hội viên đã đăng ký trước ngày lập hóa đơn mới được giảm theo hạng.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.PHIEN_CHOI AS p       ON p.MaPhien = i.MaPhien
               JOIN dbo.HOI_VIEN AS hv        ON hv.MaKH = p.MaKH
               JOIN dbo.HANG_THANH_VIEN AS h  ON h.MaHang = hv.MaHang
               WHERE i.TienGiamTheoHang > 0
                 AND i.TienGiamTheoHang <> CAST(ROUND(i.TienGioChoi * h.PhanTramGiamGia / 100.0, 0) AS DECIMAL(18,2)))
        THROW 50534, N'RB13 (HOA_DON.TienGiamTheoHang): Tiền giảm theo hạng phải bằng phần trăm giảm của hạng nhân tiền giờ chơi.', 1;

    IF EXISTS (SELECT 1 FROM inserted WHERE TienGiamKhuyenMai > 0 AND MaKM IS NULL)
        THROW 50535, N'RB13 (HOA_DON.TienGiamKhuyenMai): Có tiền giảm khuyến mãi thì hóa đơn phải gắn khuyến mãi.', 1;
END;
GO
