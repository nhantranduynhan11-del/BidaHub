-- 2.1b Thêm sai: họ để trống (mong đợi 50202)
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_ThemKhachHang N'   ', N'Văn', N'Bình';
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.1b lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.1b thêm khách hàng có họ để trống', 50202; END CATCH;
GO
