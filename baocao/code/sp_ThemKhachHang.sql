CREATE OR ALTER PROCEDURE dbo.sp_ThemKhachHang
    @Ho             NVARCHAR(30),
    @TenDem         NVARCHAR(30) = NULL,
    @Ten            NVARCHAR(30),
    @NgaySinh       DATE         = NULL,
    @GioiTinh       NVARCHAR(10) = NULL,
    @SoDienThoai    VARCHAR(15)  = NULL,
    @MaKH           INT          = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. Validate Họ
    SET @Ho = LTRIM(RTRIM(@Ho));
    IF @Ho IS NULL OR LEN(@Ho) = 0
        THROW 50202, N'Lỗi thêm khách hàng: Họ của khách hàng không được để trống.', 1;

    -- 2. Validate Tên
    SET @Ten = LTRIM(RTRIM(@Ten));
    IF @Ten IS NULL OR LEN(@Ten) = 0
        THROW 50203, N'Lỗi thêm khách hàng: Tên của khách hàng không được để trống.', 1;

    -- Chuẩn hóa Tên đệm
    SET @TenDem = LTRIM(RTRIM(@TenDem));
    IF LEN(@TenDem) = 0 SET @TenDem = NULL;

    -- 3. Validate Giới tính
    IF @GioiTinh IS NOT NULL
    BEGIN
        SET @GioiTinh = LTRIM(RTRIM(@GioiTinh));
        IF LEN(@GioiTinh) = 0
            SET @GioiTinh = NULL;
        ELSE IF @GioiTinh NOT IN (N'Nam', N'Nữ', N'Khác')
            THROW 50204, N'Lỗi thêm khách hàng: Giới tính không hợp lệ. Chỉ chấp nhận ''Nam'', ''Nữ'' hoặc ''Khác''.', 1;
    END

    -- 4. Validate Ngày sinh và Tuổi
    IF @NgaySinh IS NOT NULL
    BEGIN
        IF @NgaySinh > CAST(GETDATE() AS DATE)
            THROW 50205, N'Lỗi thêm khách hàng: Ngày sinh không được lớn hơn ngày hiện tại.', 1;

        IF DATEDIFF(YEAR, @NgaySinh, GETDATE()) > 120
            THROW 50206, N'Lỗi thêm khách hàng: Tuổi khách hàng không hợp lệ (vượt quá 120 tuổi).', 1;
    END

    -- 5. Validate Số điện thoại (khớp CK_KhachHangSDT_SoDienThoai: 10 chữ số bắt đầu bằng 0)
    IF @SoDienThoai IS NOT NULL
    BEGIN
        SET @SoDienThoai = LTRIM(RTRIM(@SoDienThoai));
        IF LEN(@SoDienThoai) > 0
        BEGIN
            IF @SoDienThoai NOT LIKE '0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
                THROW 50207, N'Lỗi thêm khách hàng: Số điện thoại không hợp lệ (phải gồm đúng 10 chữ số và bắt đầu bằng số 0).', 1;

            IF EXISTS (SELECT 1 FROM dbo.KHACH_HANG_SDT WHERE SoDienThoai = @SoDienThoai)
                THROW 50208, N'Lỗi thêm khách hàng: Số điện thoại này đã được đăng ký bởi khách hàng khác.', 1;
        END
        ELSE
            SET @SoDienThoai = NULL;
    END

    -- 6. Thực hiện chèn dữ liệu với Transaction
    BEGIN TRANSACTION;
    BEGIN TRY
        INSERT INTO dbo.KHACH_HANG (Ho, TenDem, Ten, NgaySinh, GioiTinh)
        VALUES (@Ho, @TenDem, @Ten, @NgaySinh, @GioiTinh);

        SET @MaKH = SCOPE_IDENTITY();

        IF @SoDienThoai IS NOT NULL
        BEGIN
            INSERT INTO dbo.KHACH_HANG_SDT (MaKH, SoDienThoai)
            VALUES (@MaKH, @SoDienThoai);
        END

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH

    -- Trả về bản ghi vừa tạo (có cột MaKH để db.goi_thu_tuc đọc được mã khách mới)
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
