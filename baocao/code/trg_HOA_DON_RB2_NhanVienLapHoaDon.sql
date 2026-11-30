CREATE OR ALTER TRIGGER dbo.trg_HOA_DON_RB2_NhanVienLapHoaDon
ON dbo.HOA_DON
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(MaNVLap) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d ON d.MaHoaDon = i.MaHoaDon
               WHERE (d.MaHoaDon IS NULL OR d.MaNVLap <> i.MaNVLap)
                 AND dbo.fn_NhanVienDangHoatDong(i.MaNVLap) = 0)
        THROW 50111, N'RB2 (HOA_DON.MaNVLap): Nhân viên đã nghỉ việc hoặc tài khoản bị khóa không được lập hóa đơn.', 1;
END;
GO
