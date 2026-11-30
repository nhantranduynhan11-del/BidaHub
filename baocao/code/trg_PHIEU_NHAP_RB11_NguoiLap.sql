CREATE OR ALTER TRIGGER dbo.trg_PHIEU_NHAP_RB11_NguoiLap
ON dbo.PHIEU_NHAP
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(MaNVLap) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d   ON d.MaPhieuNhap = i.MaPhieuNhap
               JOIN dbo.NHAN_VIEN AS nv ON nv.MaNV = i.MaNVLap
               WHERE (d.MaPhieuNhap IS NULL OR d.MaNVLap <> i.MaNVLap)
                 AND nv.ChucVu NOT IN (N'Thủ kho', N'Quản lý'))
        THROW 50512, N'RB11 (PHIEU_NHAP.MaNVLap): Người lập phiếu nhập phải có chức vụ Thủ kho hoặc Quản lý.', 1;
END;
GO
