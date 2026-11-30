CREATE OR ALTER TRIGGER dbo.trg_NHAN_VIEN_RB2_GiuQuanLyCuoi
ON dbo.NHAN_VIEN
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted)
       AND NOT (UPDATE(TinhTrangLamViec) OR UPDATE(ChucVu) OR UPDATE(MaTK)) RETURN;

    IF NOT EXISTS (SELECT 1 FROM dbo.v_QuanLyHoatDong)
        THROW 50107, N'RB2 (NHAN_VIEN.TinhTrangLamViec): Hệ thống phải còn ít nhất một quản lý đang hoạt động; không được cho nghỉ, hạ chức vụ hoặc đổi tài khoản của quản lý cuối cùng.', 1;
END;
GO
