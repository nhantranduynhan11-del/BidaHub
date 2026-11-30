CREATE OR ALTER PROCEDURE dbo.sp_SuaKhachHang
    @MaKH           INT,
    @Ho             NVARCHAR(30),
    @TenDem         NVARCHAR(30) = NULL,
    @Ten            NVARCHAR(30),
    @NgaySinh       DATE         = NULL,
    @GioiTinh       NVARCHAR(10) = NULL,
    @SoDienThoai    VARCHAR(15)  = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @MaKH IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.KHACH_HANG WHERE MaKH = @MaKH)
        THROW 50209, N'Lỗi sửa khách hàng: Không tìm thấy khách hàng với mã đã cung cấp.', 1;

    -- Validate Họ
    SET @Ho = LTRIM(RTRIM(@Ho));
    IF @Ho IS NULL OR LEN(@Ho) = 0
        THROW 50202, N'Lỗi sửa khách hàng: Họ của khách hàng không được để trống.', 1;

    -- Validate Tên
    SET @Ten = LTRIM(RTRIM(@Ten));
    IF @Ten IS NULL OR LEN(@Ten) = 0
        THROW 50203, N'Lỗi sửa khách hàng: Tên của khách hàng không được để trống.', 1;

    SET @TenDem = LTRIM(RTRIM(@TenDem));
    IF LEN(@TenDem) = 0 SET @TenDem = NULL;

    -- Validate Giới tính
    IF @GioiTinh IS NOT NULL
    BEGIN
        SET @GioiTinh = LTRIM(RTRIM(@GioiTinh));
        IF LEN(@GioiTinh) = 0
            SET @GioiTinh = NULL;
        ELSE IF @GioiTinh NOT IN (N'Nam', N'Nữ', N'Khác')
            THROW 50204, N'Lỗi sửa khách hàng: Giới tính không hợp lệ. Chỉ chấp nhận ''Nam'', ''Nữ'' hoặc ''Khác''.', 1;
    END

    -- Validate Ngày sinh và Tuổi
    IF @NgaySinh IS NOT NULL
    BEGIN
        IF @NgaySinh > CAST(GETDATE() AS DATE)
            THROW 50205, N'Lỗi sửa khách hàng: Ngày sinh không được lớn hơn ngày hiện tại.', 1;

        IF DATEDIFF(YEAR, @NgaySinh, GETDATE()) > 120
            THROW 50206, N'Lỗi sửa khách hàng: Tuổi khách hàng không hợp lệ (vượt quá 120 tuổi).', 1;
    END

    -- Validate Số điện thoại
    IF @SoDienThoai IS NOT NULL
    BEGIN
        SET @SoDienThoai = LTRIM(RTRIM(@SoDienThoai));
        IF LEN(@SoDienThoai) > 0
        BEGIN
            IF @SoDienThoai NOT LIKE '0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
                THROW 50207, N'Lỗi sửa khách hàng: Số điện thoại không hợp lệ (phải gồm đúng 10 chữ số và bắt đầu bằng số 0).', 1;

            IF EXISTS (SELECT 1 FROM dbo.KHACH_HANG_SDT WHERE SoDienThoai = @SoDienThoai AND MaKH <> @MaKH)
                THROW 50208, N'Lỗi sửa khách hàng: Số điện thoại này đã được đăng ký bởi khách hàng khác.', 1;
        END
        ELSE
            SET @SoDienThoai = NULL;
    END

    -- Thực hiện cập nhật
    BEGIN TRANSACTION;
    BEGIN TRY
        UPDATE dbo.KHACH_HANG
        SET Ho = @Ho,
            TenDem = @TenDem,
            Ten = @Ten,
            NgaySinh = @NgaySinh,
            GioiTinh = @GioiTinh
        WHERE MaKH = @MaKH;

        IF @SoDienThoai IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.KHACH_HANG_SDT WHERE MaKH = @MaKH AND SoDienThoai = @SoDienThoai)
            BEGIN
                DELETE FROM dbo.KHACH_HANG_SDT WHERE MaKH = @MaKH;
                INSERT INTO dbo.KHACH_HANG_SDT (MaKH, SoDienThoai)
                VALUES (@MaKH, @SoDienThoai);
            END
        END

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH

    -- Trả về dữ liệu sau khi sửa
    SELECT
        kh.MaKH,
        kh.Ho,
        kh.TenDem,
        kh.Ten,
        CONCAT_WS(N' ', kh.Ho, kh.TenDem, kh.Ten) AS HoTen,
        kh.NgaySinh,
        kh.GioiTinh,
        @SoDienThoai AS SoDienThoai
    FROM dbo.KHACH_HANG AS kh
    WHERE kh.MaKH = @MaKH;
END;
GO
