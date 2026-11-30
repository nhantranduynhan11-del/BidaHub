CREATE OR ALTER TRIGGER dbo.trg_HOA_DON_RB15_BaoVeDiemCong
ON dbo.HOA_DON
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(DiemCong) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN deleted AS d            ON d.MaHoaDon = i.MaHoaDon
               JOIN dbo.PHIEN_CHOI AS pc    ON pc.MaPhien = i.MaPhien
               LEFT JOIN dbo.HOI_VIEN AS hv ON hv.MaKH = pc.MaKH
               WHERE d.TrangThaiThanhToan = N'Đã thanh toán'
                 AND i.DiemCong <> d.DiemCong
                 AND i.DiemCong <> CASE WHEN hv.MaKH IS NOT NULL THEN FLOOR(i.TongPhaiTra / 10000.0) ELSE 0 END)
        THROW 50217, N'RB15 (HOA_DON.DiemCong): Không được sửa điểm cộng của hóa đơn đã thanh toán.', 1;
END;
GO
