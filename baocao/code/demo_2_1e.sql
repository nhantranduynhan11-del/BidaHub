-- 2.1e Sửa sai: mã khách hàng không tồn tại (mong đợi 50209)
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_SuaKhachHang 9999, N'Không', NULL, N'Tồn Tại';
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.1e lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.1e sửa khách hàng không tồn tại', 50209; END CATCH;
GO
