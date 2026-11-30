CREATE OR ALTER TRIGGER dbo.trg_PHIEU_NHAP_RB11_KhoaTongTien
ON dbo.PHIEU_NHAP
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TongTien) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               OUTER APPLY (SELECT COALESCE(SUM(CAST(ct.SoLuongNhap AS DECIMAL(18,2)) * ct.DonGiaNhap), 0) AS TongTinhLai
                            FROM dbo.CHI_TIET_NHAP AS ct
                            WHERE ct.MaPhieuNhap = i.MaPhieuNhap) AS t
               WHERE i.TongTien <> t.TongTinhLai)
        THROW 50514, N'RB11 (PHIEU_NHAP.TongTien): Tổng tiền phiếu nhập phải bằng tổng số lượng nhân đơn giá của các dòng nhập.', 1;
END;
GO
