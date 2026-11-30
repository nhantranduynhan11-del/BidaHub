CREATE OR ALTER TRIGGER dbo.trg_PHIEN_CHOI_RB2_NhanVienMoPhien
ON dbo.PHIEN_CHOI
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(MaNVMoPhien) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d ON d.MaPhien = i.MaPhien
               WHERE (d.MaPhien IS NULL OR d.MaNVMoPhien <> i.MaNVMoPhien)
                 AND dbo.fn_NhanVienDangHoatDong(i.MaNVMoPhien) = 0)
        THROW 50111, N'RB2 (PHIEN_CHOI.MaNVMoPhien): Nhân viên đã nghỉ việc hoặc tài khoản bị khóa không được mở phiên chơi.', 1;
END;
GO
