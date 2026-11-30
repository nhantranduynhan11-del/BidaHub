-- 2.1d Sửa hợp lệ: đổi tên MaKH 1 từ "Bình" thành "Bình Minh"
BEGIN TRY
    BEGIN TRANSACTION;
    SELECT N'2.1d trước' AS Ca, MaKH, Ho, TenDem, Ten FROM dbo.KHACH_HANG WHERE MaKH = 1;
    EXEC dbo.sp_SuaKhachHang 1, N'Trần', N'Văn', N'Bình Minh', '1992-06-15', N'Nam', '0903123456';
    DECLARE @TenMoi NVARCHAR(30) = (SELECT Ten FROM dbo.KHACH_HANG WHERE MaKH = 1);
    ROLLBACK TRANSACTION;
    DECLARE @Dat BIT = CASE WHEN @TenMoi = N'Bình Minh' THEN 1 ELSE 0 END;
    DECLARE @ChiTiet NVARCHAR(400) = CONCAT(N'tên mới: ', @TenMoi, N'; ROLLBACK');
    EXEC #KiemTra N'2.1d sửa tên khách hàng MaKH 1', @Dat, @ChiTiet;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT  2.1d bị chặn nhầm  ->  ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
GO
