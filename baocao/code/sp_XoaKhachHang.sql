CREATE OR ALTER PROCEDURE dbo.sp_XoaKhachHang
    @MaKH INT
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. Kiểm tra tồn tại
    IF @MaKH IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.KHACH_HANG WHERE MaKH = @MaKH)
        THROW 50209, N'Lỗi xóa khách hàng: Không tìm thấy khách hàng với mã đã cung cấp.', 1;

    -- 2. Kiểm tra ràng buộc phiếu đặt bàn (PHIEU_DAT_BAN)
    IF OBJECT_ID('dbo.PHIEU_DAT_BAN', 'U') IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.PHIEU_DAT_BAN WHERE MaKH = @MaKH)
            THROW 50210, N'Lỗi xóa khách hàng: Không thể xóa khách hàng vì đã có lịch sử phiếu đặt bàn trong hệ thống.', 1;
    END

    -- 3. Kiểm tra ràng buộc phiên chơi (PHIEN_CHOI)
    IF OBJECT_ID('dbo.PHIEN_CHOI', 'U') IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.PHIEN_CHOI WHERE MaKH = @MaKH)
            THROW 50211, N'Lỗi xóa khách hàng: Không thể xóa khách hàng vì đã có lịch sử phiên chơi trong hệ thống.', 1;
    END

    -- 4. Kiểm tra ràng buộc hội viên có điểm tích lũy hoặc có tài khoản
    IF EXISTS (
        SELECT 1 FROM dbo.HOI_VIEN
        WHERE MaKH = @MaKH AND (DiemTichLuy > 0 OR MaTK IS NOT NULL)
    )
        THROW 50212, N'Lỗi xóa khách hàng: Không thể xóa hội viên đang có điểm tích lũy hoặc tài khoản đăng nhập.', 1;

    -- 5. Thực hiện xóa an toàn
    BEGIN TRANSACTION;
    BEGIN TRY
        DELETE FROM dbo.HOI_VIEN WHERE MaKH = @MaKH;
        DELETE FROM dbo.KHACH_HANG_SDT WHERE MaKH = @MaKH;
        DELETE FROM dbo.KHACH_HANG WHERE MaKH = @MaKH;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH

    SELECT 1 AS DaXoa, N'Đã xóa khách hàng thành công.' AS ThongBao;
END;
GO
