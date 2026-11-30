-- 2.2a Trigger 1: cấp vai trò Quản lý cho tài khoản thu ngân thungan.lan (MaTK 3) (mong đợi 50101)
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.DUOC_CAP (MaTK, MaVaiTro) SELECT 3, MaVaiTro FROM dbo.VAI_TRO WHERE TenVaiTro = N'Quản lý';
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.2a lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.2a cấp vai trò Quản lý cho tài khoản thu ngân', 50101; END CATCH;
GO
