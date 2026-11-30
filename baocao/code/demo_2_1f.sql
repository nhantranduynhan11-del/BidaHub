-- 2.1f Xóa sai: MaKH 1 đã có phiếu đặt bàn (mong đợi 50210)
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_XoaKhachHang 1;
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.1f lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.1f xóa khách hàng đã có phiếu đặt bàn', 50210; END CATCH;
GO
