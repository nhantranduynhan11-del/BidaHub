CREATE OR ALTER TRIGGER dbo.trg_HOA_DON_RB15_TichDiemHoiVien
ON dbo.HOA_DON
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.PHIEN_CHOI AS pc    ON pc.MaPhien = i.MaPhien
               LEFT JOIN dbo.HOI_VIEN AS hv ON hv.MaKH = pc.MaKH
               WHERE hv.MaKH IS NULL AND i.DiemCong > 0)
        THROW 50216, N'RB15 (HOA_DON.DiemCong): Hóa đơn của khách không phải hội viên không được cộng điểm.', 1;

    -- Chỉ xét hóa đơn đã thanh toán từ trước lệnh này; hóa đơn vừa chuyển sang 'Đã thanh toán' được ghi
    -- DiemCong đúng công thức ở bước dưới
    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN deleted AS d       ON d.MaHoaDon = i.MaHoaDon
               JOIN dbo.PHIEN_CHOI AS pc ON pc.MaPhien = i.MaPhien
               JOIN dbo.HOI_VIEN AS hv ON hv.MaKH = pc.MaKH
               WHERE d.TrangThaiThanhToan = N'Đã thanh toán'
                 AND i.TrangThaiThanhToan = N'Đã thanh toán'
                 AND i.DiemCong <> 0
                 AND i.DiemCong <> FLOOR(i.TongPhaiTra / 10000.0))
        THROW 50217, N'RB15 (HOA_DON.DiemCong): Điểm cộng phải bằng 1 điểm cho mỗi 10.000 đồng tổng phải trả.', 1;

    IF NOT UPDATE(TrangThaiThanhToan) RETURN;

    UPDATE hd
    SET hd.DiemCong = FLOOR(hd.TongPhaiTra / 10000.0)
    FROM dbo.HOA_DON AS hd
    JOIN inserted AS i        ON i.MaHoaDon = hd.MaHoaDon
    LEFT JOIN deleted AS d    ON d.MaHoaDon = i.MaHoaDon
    JOIN dbo.PHIEN_CHOI AS pc ON pc.MaPhien = i.MaPhien
    JOIN dbo.HOI_VIEN AS hv   ON hv.MaKH = pc.MaKH
    WHERE i.TrangThaiThanhToan = N'Đã thanh toán'
      AND (d.MaHoaDon IS NULL OR d.TrangThaiThanhToan <> N'Đã thanh toán')
      AND hd.DiemCong <> FLOOR(hd.TongPhaiTra / 10000.0);

    WITH HoaDonMoiThanhToan AS (
        SELECT pc.MaKH, FLOOR(i.TongPhaiTra / 10000.0) AS DiemDuocCong
        FROM inserted AS i
        LEFT JOIN deleted AS d    ON d.MaHoaDon = i.MaHoaDon
        JOIN dbo.PHIEN_CHOI AS pc ON pc.MaPhien = i.MaPhien
        JOIN dbo.HOI_VIEN AS hv   ON hv.MaKH = pc.MaKH
        WHERE i.TrangThaiThanhToan = N'Đã thanh toán'
          AND (d.MaHoaDon IS NULL OR d.TrangThaiThanhToan <> N'Đã thanh toán')
    )
    UPDATE hv
    SET hv.DiemTichLuy = hv.DiemTichLuy + x.TongDiemThem
    FROM dbo.HOI_VIEN AS hv
    JOIN (SELECT MaKH, SUM(DiemDuocCong) AS TongDiemThem
          FROM HoaDonMoiThanhToan
          WHERE DiemDuocCong > 0
          GROUP BY MaKH) AS x ON x.MaKH = hv.MaKH;
END;
GO
