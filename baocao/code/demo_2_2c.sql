-- 2.2c Trigger 1: cấp vai trò Thu ngân cho tài khoản hội viên tranbinh92 (MaTK 12) (mong đợi 50103)
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.DUOC_CAP (MaTK, MaVaiTro) SELECT 12, MaVaiTro FROM dbo.VAI_TRO WHERE TenVaiTro = N'Thu ngân';
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.2c lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.2c cấp vai trò Thu ngân cho tài khoản hội viên', 50103; END CATCH;
GO
