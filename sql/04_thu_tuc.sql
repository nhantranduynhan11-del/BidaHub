USE BidaHub;
GO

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

    SET @Ho = LTRIM(RTRIM(@Ho));
    IF @Ho IS NULL OR LEN(@Ho) = 0
        THROW 50001, N'Lỗi thêm khách hàng: Họ của khách hàng không được để trống.', 1;

    SET @Ten = LTRIM(RTRIM(@Ten));
    IF @Ten IS NULL OR LEN(@Ten) = 0
        THROW 50002, N'Lỗi thêm khách hàng: Tên của khách hàng không được để trống.', 1;

    SET @TenDem = LTRIM(RTRIM(@TenDem));
    IF LEN(@TenDem) = 0 SET @TenDem = NULL;

    IF @GioiTinh IS NOT NULL
    BEGIN
        SET @GioiTinh = LTRIM(RTRIM(@GioiTinh));
        IF LEN(@GioiTinh) = 0
            SET @GioiTinh = NULL;
        ELSE IF @GioiTinh NOT IN (N'Nam', N'Nữ', N'Khác')
            THROW 50003, N'Lỗi thêm khách hàng: Giới tính không hợp lệ. Chỉ chấp nhận ''Nam'', ''Nữ'' hoặc ''Khác''.', 1;
    END

    IF @NgaySinh IS NOT NULL
    BEGIN
        IF @NgaySinh > CAST(GETDATE() AS DATE)
            THROW 50004, N'Lỗi thêm khách hàng: Ngày sinh không được lớn hơn ngày hiện tại.', 1;

        IF DATEDIFF(YEAR, @NgaySinh, GETDATE()) > 120
            THROW 50005, N'Lỗi thêm khách hàng: Tuổi khách hàng không hợp lệ (vượt quá 120 tuổi).', 1;
    END

    IF @SoDienThoai IS NOT NULL
    BEGIN
        SET @SoDienThoai = LTRIM(RTRIM(@SoDienThoai));
        IF LEN(@SoDienThoai) > 0
        BEGIN
            IF @SoDienThoai NOT LIKE '0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
                THROW 50006, N'Lỗi thêm khách hàng: Số điện thoại không hợp lệ (phải gồm đúng 10 chữ số và bắt đầu bằng số 0).', 1;

            IF EXISTS (SELECT 1 FROM dbo.KHACH_HANG_SDT WHERE SoDienThoai = @SoDienThoai)
                THROW 50007, N'Lỗi thêm khách hàng: Số điện thoại này đã được đăng ký bởi khách hàng khác.', 1;
        END
        ELSE
            SET @SoDienThoai = NULL;
    END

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
        THROW 50008, N'Lỗi sửa khách hàng: Không tìm thấy khách hàng với mã đã cung cấp.', 1;

    SET @Ho = LTRIM(RTRIM(@Ho));
    IF @Ho IS NULL OR LEN(@Ho) = 0
        THROW 50001, N'Lỗi sửa khách hàng: Họ của khách hàng không được để trống.', 1;

    SET @Ten = LTRIM(RTRIM(@Ten));
    IF @Ten IS NULL OR LEN(@Ten) = 0
        THROW 50002, N'Lỗi sửa khách hàng: Tên của khách hàng không được để trống.', 1;

    SET @TenDem = LTRIM(RTRIM(@TenDem));
    IF LEN(@TenDem) = 0 SET @TenDem = NULL;

    IF @GioiTinh IS NOT NULL
    BEGIN
        SET @GioiTinh = LTRIM(RTRIM(@GioiTinh));
        IF LEN(@GioiTinh) = 0
            SET @GioiTinh = NULL;
        ELSE IF @GioiTinh NOT IN (N'Nam', N'Nữ', N'Khác')
            THROW 50003, N'Lỗi sửa khách hàng: Giới tính không hợp lệ. Chỉ chấp nhận ''Nam'', ''Nữ'' hoặc ''Khác''.', 1;
    END

    IF @NgaySinh IS NOT NULL
    BEGIN
        IF @NgaySinh > CAST(GETDATE() AS DATE)
            THROW 50004, N'Lỗi sửa khách hàng: Ngày sinh không được lớn hơn ngày hiện tại.', 1;

        IF DATEDIFF(YEAR, @NgaySinh, GETDATE()) > 120
            THROW 50005, N'Lỗi sửa khách hàng: Tuổi khách hàng không hợp lệ (vượt quá 120 tuổi).', 1;
    END

    IF @SoDienThoai IS NOT NULL
    BEGIN
        SET @SoDienThoai = LTRIM(RTRIM(@SoDienThoai));
        IF LEN(@SoDienThoai) > 0
        BEGIN
            IF @SoDienThoai NOT LIKE '0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
                THROW 50006, N'Lỗi sửa khách hàng: Số điện thoại không hợp lệ (phải gồm đúng 10 chữ số và bắt đầu bằng số 0).', 1;

            IF EXISTS (SELECT 1 FROM dbo.KHACH_HANG_SDT WHERE SoDienThoai = @SoDienThoai AND MaKH <> @MaKH)
                THROW 50007, N'Lỗi sửa khách hàng: Số điện thoại này đã được đăng ký bởi khách hàng khác.', 1;
        END
        ELSE
            SET @SoDienThoai = NULL;
    END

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

CREATE OR ALTER PROCEDURE dbo.sp_XoaKhachHang
    @MaKH INT
AS
BEGIN
    SET NOCOUNT ON;

    IF @MaKH IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.KHACH_HANG WHERE MaKH = @MaKH)
        THROW 50008, N'Lỗi xóa khách hàng: Không tìm thấy khách hàng với mã đã cung cấp.', 1;

    IF OBJECT_ID('dbo.PHIEU_DAT_BAN', 'U') IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.PHIEU_DAT_BAN WHERE MaKH = @MaKH)
            THROW 50009, N'Lỗi xóa khách hàng: Không thể xóa khách hàng vì đã có lịch sử phiếu đặt bàn trong hệ thống.', 1;
    END

    IF OBJECT_ID('dbo.PHIEN_CHOI', 'U') IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.PHIEN_CHOI WHERE MaKH = @MaKH)
            THROW 50010, N'Lỗi xóa khách hàng: Không thể xóa khách hàng vì đã có lịch sử phiên chơi trong hệ thống.', 1;
    END

    IF EXISTS (
        SELECT 1 FROM dbo.HOI_VIEN
        WHERE MaKH = @MaKH AND (DiemTichLuy > 0 OR MaTK IS NOT NULL)
    )
        THROW 50011, N'Lỗi xóa khách hàng: Không thể xóa hội viên đang có điểm tích lũy hoặc tài khoản đăng nhập.', 1;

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

CREATE OR ALTER PROCEDURE dbo.sp_TraCuuKhachHang
    @TuKhoa         NVARCHAR(100) = NULL,
    @GioiTinh       NVARCHAR(10)  = NULL,
    @LoaiKhach      NVARCHAR(20)  = NULL,
    @MaHang         INT           = NULL,
    @SapXepTheo     VARCHAR(20)   = 'Ten',
    @HuongSapXep    VARCHAR(5)    = 'ASC'
AS
BEGIN
    SET NOCOUNT ON;

    SET @TuKhoa = LTRIM(RTRIM(@TuKhoa));
    IF LEN(@TuKhoa) = 0 SET @TuKhoa = NULL;

    SET @GioiTinh = LTRIM(RTRIM(@GioiTinh));
    IF LEN(@GioiTinh) = 0 SET @GioiTinh = NULL;

    SET @LoaiKhach = LTRIM(RTRIM(@LoaiKhach));
    IF LEN(@LoaiKhach) = 0 SET @LoaiKhach = NULL;

    ;WITH DanhSachSDT AS (
        SELECT
            MaKH,
            STRING_AGG(SoDienThoai, ', ') WITHIN GROUP (ORDER BY SoDienThoai) AS TatCaSDT,
            MIN(SoDienThoai) AS SoDienThoaiChinh
        FROM dbo.KHACH_HANG_SDT
        GROUP BY MaKH
    ),
    KetQuaChuaSapXep AS (
        SELECT
            kh.MaKH,
            kh.Ho,
            kh.TenDem,
            kh.Ten,
            CONCAT_WS(N' ', kh.Ho, kh.TenDem, kh.Ten) AS HoTen,
            kh.NgaySinh,
            DATEDIFF(YEAR, kh.NgaySinh, GETDATE())
              - CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, kh.NgaySinh, GETDATE()), kh.NgaySinh)
                          > CONVERT(DATE, GETDATE()) THEN 1 ELSE 0 END AS Tuoi,
            kh.GioiTinh,
            ISNULL(sdt.TatCaSDT, N'Chưa có') AS SoDienThoai,
            sdt.SoDienThoaiChinh,
            CASE WHEN hv.MaKH IS NOT NULL THEN 1 ELSE 0 END AS LaHoiVien,
            CASE WHEN hv.MaKH IS NOT NULL THEN N'Hội viên' ELSE N'Khách vãng lai' END AS LoaiKhachHang,
            hv.NgayDangKy,
            ISNULL(hv.DiemTichLuy, 0) AS DiemTichLuy,
            htv.MaHang,
            ISNULL(htv.TenHang, N'Chưa có') AS TenHang,
            ISNULL(htv.PhanTramGiamGia, 0.00) AS PhanTramGiamGia
        FROM dbo.KHACH_HANG AS kh
        LEFT JOIN DanhSachSDT AS sdt        ON kh.MaKH = sdt.MaKH
        LEFT JOIN dbo.HOI_VIEN AS hv        ON kh.MaKH = hv.MaKH
        LEFT JOIN dbo.HANG_THANH_VIEN AS htv ON hv.MaHang = htv.MaHang
        WHERE
            (@TuKhoa IS NULL
             OR CONCAT_WS(N' ', kh.Ho, kh.TenDem, kh.Ten) LIKE N'%' + @TuKhoa + N'%'
             OR sdt.TatCaSDT LIKE '%' + @TuKhoa + '%')
            AND (@GioiTinh IS NULL OR kh.GioiTinh = @GioiTinh)
            AND (
                @LoaiKhach IS NULL
                OR (@LoaiKhach = 'HoiVien' AND hv.MaKH IS NOT NULL)
                OR (@LoaiKhach = 'VangLai' AND hv.MaKH IS NULL)
            )
            AND (@MaHang IS NULL OR htv.MaHang = @MaHang)
    )
    SELECT *
    FROM KetQuaChuaSapXep
    ORDER BY
        CASE WHEN @SapXepTheo = 'Ten' AND @HuongSapXep = 'ASC' THEN Ten END ASC,
        CASE WHEN @SapXepTheo = 'Ten' AND @HuongSapXep = 'DESC' THEN Ten END DESC,
        CASE WHEN @SapXepTheo = 'MaKH' AND @HuongSapXep = 'ASC' THEN MaKH END ASC,
        CASE WHEN @SapXepTheo = 'MaKH' AND @HuongSapXep = 'DESC' THEN MaKH END DESC,
        CASE WHEN @SapXepTheo = 'DiemTichLuy' AND @HuongSapXep = 'ASC' THEN DiemTichLuy END ASC,
        CASE WHEN @SapXepTheo = 'DiemTichLuy' AND @HuongSapXep = 'DESC' THEN DiemTichLuy END DESC,
        CASE WHEN @SapXepTheo = 'NgaySinh' AND @HuongSapXep = 'ASC' THEN NgaySinh END ASC,
        CASE WHEN @SapXepTheo = 'NgaySinh' AND @HuongSapXep = 'DESC' THEN NgaySinh END DESC,
        MaKH ASC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_ThongKeDoanhThu
    @TuNgay DATE,
    @DenNgay DATE,
    @DoanhThuToiThieu DECIMAL(18,2) = 0
AS
BEGIN
    SET NOCOUNT ON;

    IF @TuNgay IS NULL
       OR @DenNgay IS NULL
       OR @TuNgay > @DenNgay
       OR @DenNgay = '9999-12-31'
    BEGIN
        THROW 50301,
              N'Khoảng thời gian thống kê không hợp lệ.',
              1;
    END;

    IF @DoanhThuToiThieu IS NULL
       OR @DoanhThuToiThieu < 0
    BEGIN
        THROW 50302,
              N'Doanh thu tối thiểu không hợp lệ.',
              1;
    END;

    SELECT
        CAST(gd.ThoiDiemThanhToan AS DATE) AS NgayThanhToan,

        COUNT(gd.MaGD) AS SoGiaoDichThanhCong,

        COUNT(DISTINCT hd.MaHoaDon) AS SoHoaDon,

        COUNT(DISTINCT pc.MaPhien) AS SoPhienChoi,

        SUM(gd.SoTien) AS TongDoanhThu

    FROM dbo.GIAO_DICH_THANH_TOAN AS gd

    INNER JOIN dbo.HOA_DON AS hd
        ON gd.MaHoaDon = hd.MaHoaDon

    INNER JOIN dbo.PHIEN_CHOI AS pc
        ON hd.MaPhien = pc.MaPhien

    WHERE gd.TrangThai = N'Thành công'
      AND gd.ThoiDiemThanhToan >= @TuNgay
      AND gd.ThoiDiemThanhToan < DATEADD(DAY, 1, @DenNgay)

    GROUP BY
        CAST(gd.ThoiDiemThanhToan AS DATE)

    HAVING SUM(gd.SoTien) >= @DoanhThuToiThieu

    ORDER BY NgayThanhToan DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_DanhSachLoaiBan
AS
BEGIN
    SET NOCOUNT ON;

    SELECT lb.MaLoaiBan,
           lb.TenLoai,
           lb.MoTa,
           COUNT(b.MaBan) AS TongSoBan
    FROM dbo.LOAI_BAN AS lb
    LEFT JOIN dbo.BAN AS b ON b.MaLoaiBan = lb.MaLoaiBan
    GROUP BY lb.MaLoaiBan, lb.TenLoai, lb.MoTa
    ORDER BY lb.MaLoaiBan;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_ChiTietBanTheoKhungGio
    @MaLoaiBan  INT,
    @GioBatDau  DATETIME2(0),
    @GioKetThuc DATETIME2(0)
AS
BEGIN
    SET NOCOUNT ON;

    IF @GioBatDau IS NULL OR @GioKetThuc IS NULL OR @GioKetThuc <= @GioBatDau
        THROW 50401, N'Thời gian tra cứu không hợp lệ: giờ kết thúc phải sau giờ bắt đầu.', 1;

    IF @MaLoaiBan IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.LOAI_BAN WHERE MaLoaiBan = @MaLoaiBan)
        THROW 50402, N'Không tìm thấy loại bàn cần tra cứu.', 1;

    SELECT b.MaBan,
           b.TenBan,
           kv.TenKhuVuc,
           b.SucChuaDeXuat,
           b.TrangThai AS TrangThaiHienTai,
           CASE
               WHEN b.TrangThai IN (N'Đang bảo trì', N'Ngưng sử dụng') THEN 0
               WHEN EXISTS (
                   SELECT 1
                   FROM dbo.DOAN_SU_DUNG_BAN AS d
                   WHERE d.MaBan = b.MaBan
                     AND d.GioBatDauDung < @GioKetThuc
                     AND @GioBatDau < ISNULL(d.GioKetThucDung, CAST('9999-12-31 23:59:59' AS DATETIME2(0)))
               ) THEN 0
               WHEN EXISTS (
                   SELECT 1
                   FROM dbo.GIU_BAN AS g
                   JOIN dbo.PHIEU_DAT_BAN AS p ON p.MaDatBan = g.MaDatBan
                   WHERE g.MaBan = b.MaBan
                     AND p.TrangThai = N'Đã xác nhận'
                     AND p.GioBatDauDuKien < @GioKetThuc
                     AND @GioBatDau < p.GioKetThucDuKien
               ) THEN 0
               ELSE 1
           END AS KhaDungTrongKhung,
           CASE
               WHEN b.TrangThai IN (N'Đang bảo trì', N'Ngưng sử dụng') THEN b.TrangThai
               WHEN EXISTS (
                   SELECT 1
                   FROM dbo.DOAN_SU_DUNG_BAN AS d
                   WHERE d.MaBan = b.MaBan
                     AND d.GioBatDauDung < @GioKetThuc
                     AND @GioBatDau < ISNULL(d.GioKetThucDung, CAST('9999-12-31 23:59:59' AS DATETIME2(0)))
               ) THEN N'Trùng lịch phiên chơi'
               WHEN EXISTS (
                   SELECT 1
                   FROM dbo.GIU_BAN AS g
                   JOIN dbo.PHIEU_DAT_BAN AS p ON p.MaDatBan = g.MaDatBan
                   WHERE g.MaBan = b.MaBan
                     AND p.TrangThai = N'Đã xác nhận'
                     AND p.GioBatDauDuKien < @GioKetThuc
                     AND @GioBatDau < p.GioKetThucDuKien
               ) THEN N'Đã có phiếu đặt xác nhận'
               ELSE N'Còn trống'
           END AS LyDoBan
    FROM dbo.BAN AS b
    JOIN dbo.KHU_VUC AS kv ON kv.MaKhuVuc = b.MaKhuVuc
    WHERE b.MaLoaiBan = @MaLoaiBan
    ORDER BY b.MaBan;
END;
GO
