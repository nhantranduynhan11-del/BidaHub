CREATE OR ALTER TRIGGER dbo.trg_TAI_KHOAN_RB2_GiuQuanLyCuoi
ON dbo.TAI_KHOAN
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted) AND NOT UPDATE(TrangThai) RETURN;

    IF NOT EXISTS (SELECT 1 FROM dbo.v_QuanLyHoatDong)
        THROW 50107, N'RB2 (TAI_KHOAN.TrangThai): Hệ thống phải còn ít nhất một quản lý đang hoạt động; không được khóa hoặc xóa tài khoản quản lý cuối cùng.', 1;
END;
GO
