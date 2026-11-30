-- 2.1a Thêm khách hàng hợp lệ: MaKH tự sinh, số điện thoại lưu vào KHACH_HANG_SDT
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @Truoc INT = (SELECT COUNT(*) FROM dbo.KHACH_HANG);
    EXEC dbo.sp_ThemKhachHang N'Lý', N'Hải', N'Nam', '1997-05-15', N'Nam', '0919998877';
    DECLARE @Sau INT = (SELECT COUNT(*) FROM dbo.KHACH_HANG);
    DECLARE @CoSdt INT = (SELECT COUNT(*) FROM dbo.KHACH_HANG_SDT WHERE SoDienThoai = '0919998877');
    ROLLBACK TRANSACTION;
    DECLARE @Dat BIT = CASE WHEN @Sau = @Truoc + 1 AND @CoSdt = 1 THEN 1 ELSE 0 END;
    DECLARE @ChiTiet NVARCHAR(400) = CONCAT(N'số khách ', @Truoc, N' -> ', @Sau, N', đã lưu số điện thoại; ROLLBACK');
    EXEC #KiemTra N'2.1a thêm khách hàng hợp lệ', @Dat, @ChiTiet;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT  2.1a bị chặn nhầm  ->  ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
GO
