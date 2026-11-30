-- 2.2d Trigger 1: gán tài khoản của hội viên (MaTK 12) cho nhân viên NV 5 (mong đợi 50104)
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.NHAN_VIEN SET MaTK = 12 WHERE MaNV = 5;
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.2d lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.2d gán tài khoản hội viên cho nhân viên', 50104; END CATCH;
GO
