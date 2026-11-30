CREATE OR ALTER TRIGGER dbo.trg_GIAO_DICH_THANH_TOAN_RB2_NhanVienXacNhan
ON dbo.GIAO_DICH_THANH_TOAN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(MaNVXacNhan) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d ON d.MaGD = i.MaGD
               WHERE (d.MaGD IS NULL OR d.MaNVXacNhan <> i.MaNVXacNhan)
                 AND dbo.fn_NhanVienDangHoatDong(i.MaNVXacNhan) = 0)
        THROW 50111, N'RB2 (GIAO_DICH_THANH_TOAN.MaNVXacNhan): Nhân viên đã nghỉ việc hoặc tài khoản bị khóa không được xác nhận thanh toán.', 1;
END;
GO
