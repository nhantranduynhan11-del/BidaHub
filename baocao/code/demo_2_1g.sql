-- 2.1g Xóa hợp lệ: MaKH 10 chưa phát sinh giao dịch
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_XoaKhachHang 10;
    DECLARE @ConLai INT = (SELECT COUNT(*) FROM dbo.KHACH_HANG WHERE MaKH = 10);
    ROLLBACK TRANSACTION;
    DECLARE @Dat BIT = CASE WHEN @ConLai = 0 THEN 1 ELSE 0 END;
    EXEC #KiemTra N'2.1g xóa khách hàng MaKH 10 chưa có giao dịch', @Dat, N'đã xóa; ROLLBACK';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT  2.1g bị chặn nhầm  ->  ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
GO
