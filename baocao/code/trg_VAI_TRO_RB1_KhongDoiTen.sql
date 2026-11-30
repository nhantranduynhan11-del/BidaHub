CREATE OR ALTER TRIGGER dbo.trg_VAI_TRO_RB1_KhongDoiTen
ON dbo.VAI_TRO
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TenVaiTro) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN deleted AS d ON d.MaVaiTro = i.MaVaiTro
               WHERE d.TenVaiTro <> i.TenVaiTro)
        THROW 50113, N'RB1 (VAI_TRO.TenVaiTro): Không được đổi tên vai trò đã có vì tên vai trò quyết định quyền của mọi tài khoản được cấp.', 1;
END;
GO
