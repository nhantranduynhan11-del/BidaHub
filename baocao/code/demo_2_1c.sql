-- 2.1c Thêm sai: số điện thoại đã thuộc khách hàng khác (0903123456 của MaKH 1, mong đợi 50208)
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_ThemKhachHang N'Lê', NULL, N'Toàn', NULL, N'Nam', '0903123456';
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.1c lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.1c thêm khách hàng trùng số điện thoại', 50208; END CATCH;
GO
