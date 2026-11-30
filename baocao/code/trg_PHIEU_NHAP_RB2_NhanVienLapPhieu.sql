CREATE OR ALTER TRIGGER dbo.trg_PHIEU_NHAP_RB2_NhanVienLapPhieu
ON dbo.PHIEU_NHAP
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(MaNVLap) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d ON d.MaPhieuNhap = i.MaPhieuNhap
               WHERE (d.MaPhieuNhap IS NULL OR d.MaNVLap <> i.MaNVLap)
                 AND dbo.fn_NhanVienDangHoatDong(i.MaNVLap) = 0)
        THROW 50111, N'RB2 (PHIEU_NHAP.MaNVLap): Nhân viên đã nghỉ việc hoặc tài khoản bị khóa không được lập phiếu nhập.', 1;
END;
GO
