-- 2.2b Trigger 1: cấp vai trò Hội viên cho tài khoản nhân viên (mong đợi 50102)
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.DUOC_CAP (MaTK, MaVaiTro) SELECT 3, MaVaiTro FROM dbo.VAI_TRO WHERE TenVaiTro = N'Hội viên';
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.2b lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.2b cấp vai trò Hội viên cho tài khoản nhân viên', 50102; END CATCH;
GO
