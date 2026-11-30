CREATE OR ALTER TRIGGER dbo.trg_CHI_TIET_NHAP_RB11_TinhTongTien
ON dbo.CHI_TIET_NHAP
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    WITH PhieuBiAnhHuong AS (
        SELECT MaPhieuNhap FROM inserted
        UNION
        SELECT MaPhieuNhap FROM deleted
    ),
    TongTienMoi AS (
        SELECT p.MaPhieuNhap,
               COALESCE(SUM(CAST(ct.SoLuongNhap AS DECIMAL(18,2)) * ct.DonGiaNhap), 0) AS TongTien
        FROM PhieuBiAnhHuong AS p
        LEFT JOIN dbo.CHI_TIET_NHAP AS ct ON ct.MaPhieuNhap = p.MaPhieuNhap
        GROUP BY p.MaPhieuNhap
    )
    UPDATE pn
    SET pn.TongTien = t.TongTien
    FROM dbo.PHIEU_NHAP AS pn
    JOIN TongTienMoi AS t ON t.MaPhieuNhap = pn.MaPhieuNhap;
END;
GO
