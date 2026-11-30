CREATE OR ALTER TRIGGER dbo.trg_DONG_GOI_MON_RB2_NhanVienGhiMon
ON dbo.DONG_GOI_MON
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(MaNVGhiNhan) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d ON d.MaPhien = i.MaPhien AND d.SoThuTuDong = i.SoThuTuDong
               WHERE (d.MaPhien IS NULL OR d.MaNVGhiNhan <> i.MaNVGhiNhan)
                 AND dbo.fn_NhanVienDangHoatDong(i.MaNVGhiNhan) = 0)
        THROW 50111, N'RB2 (DONG_GOI_MON.MaNVGhiNhan): Nhân viên đã nghỉ việc hoặc tài khoản bị khóa không được ghi gọi món.', 1;
END;
GO
