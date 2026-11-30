-- 2.2e Trigger 1: xóa hội viên MaKH 5 khi tài khoản hoangyen.hv vẫn còn vai trò Hội viên (mong đợi 50112)
BEGIN TRY
    BEGIN TRANSACTION;
    DELETE FROM dbo.HOI_VIEN WHERE MaKH = 5;
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.2e lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.2e xóa hội viên khi tài khoản còn vai trò Hội viên', 50112; END CATCH;
GO
