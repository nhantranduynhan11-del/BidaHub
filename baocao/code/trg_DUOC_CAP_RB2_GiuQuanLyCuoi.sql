CREATE OR ALTER TRIGGER dbo.trg_DUOC_CAP_RB2_GiuQuanLyCuoi
ON dbo.DUOC_CAP
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted) AND NOT (UPDATE(MaTK) OR UPDATE(MaVaiTro)) RETURN;

    IF NOT EXISTS (SELECT 1 FROM dbo.v_QuanLyHoatDong)
        THROW 50107, N'RB2 (DUOC_CAP.MaVaiTro): Hệ thống phải còn ít nhất một quản lý đang hoạt động; không được gỡ vai trò Quản lý của quản lý cuối cùng.', 1;
END;
GO
