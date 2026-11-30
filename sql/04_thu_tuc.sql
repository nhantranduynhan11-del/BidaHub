-- ============================================================================
-- sql/04_thu_tuc.sql: toàn bộ thủ tục của BidaHub.
--
--   Mục              Thủ tục                                             Người viết
--   2.1              sp_ThemKhachHang, sp_SuaKhachHang, sp_XoaKhachHang   Đào Huy Phong
--   2.3 thủ tục 1    sp_TraCuuKhachHang                                  Đào Huy Phong
--   2.3 thủ tục 2    sp_ThongKeDoanhThu                                  Phạm Phúc Khang
--   Phụ trợ app      sp_DanhSachNhanVien                                 Trần Duy Nhân
--   Phụ trợ app      sp_DanhSachLoaiBan, sp_ChiTietBanTheoKhungGio       Hoàng Phạm Tiến Thành
--   Thủ tục thêm     sp_ThongKeChiTieuKhachHang                          Đào Huy Phong
--
-- Chạy sau 03_trigger.sql. Thủ tục báo lỗi bằng THROW với mã trong dải của người viết
-- (Phong 50200-50299, Thành 50300-50399, Khang 50500-50599); ứng dụng hiện nguyên văn câu lỗi.
-- ============================================================================
USE BidaHub;
GO

-- ############################################################################
-- MỤC 2.1. THỦ TỤC THÊM, SỬA, XÓA TRÊN BẢNG KHACH_HANG · Người viết: Đào Huy Phong
-- ############################################################################

-- ----------------------------------------------------------------------------
-- sp_ThemKhachHang  (mục 2.1, thêm)
--   Thêm khách hàng mới: kiểm tra dữ liệu, MaKH tự sinh (IDENTITY), lưu số điện thoại vào KHACH_HANG_SDT;
--   cuối thủ tục SELECT dòng vừa thêm để ứng dụng đọc được MaKH (db.goi_thu_tuc không đọc tham số OUTPUT).
--   Mã lỗi: 50202 họ trống, 50203 tên trống, 50204 giới tính không thuộc Nam/Nữ/Khác,
--           50205 ngày sinh ở tương lai, 50206 quá 120 tuổi, 50207 số điện thoại không phải 10 số bắt đầu bằng 0,
--           50208 số điện thoại đã thuộc khách hàng khác.
-- ----------------------------------------------------------------------------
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

-- ----------------------------------------------------------------------------
-- sp_SuaKhachHang  (mục 2.1, sửa)
--   Cập nhật hồ sơ khách hàng và đồng bộ số điện thoại chính.
--   Mã lỗi: 50209 không có khách hàng mang mã này; 50202-50208 kiểm tra như sp_ThemKhachHang.
-- ----------------------------------------------------------------------------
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

-- ----------------------------------------------------------------------------
-- sp_XoaKhachHang  (mục 2.1, xóa)
--   Mục đích: xóa hồ sơ khách hàng tạo nhầm, dữ liệu thử hoặc khách vãng lai chưa từng phát sinh hoạt động,
--   để dọn dữ liệu rác mà không làm mất lịch sử kinh doanh.
--   Được xóa: khách chỉ mới có thông tin liên lạc (KHACH_HANG_SDT), hoặc hội viên 0 điểm, chưa liên kết
--             tài khoản, chưa chơi (dòng KHACH_HANG_SDT, HOI_VIEN đi kèm xóa theo).
--   Không được xóa: 50209 không có khách hàng; 50210 đã có phiếu đặt bàn; 50211 đã có phiên chơi;
--                   50212 hội viên còn điểm tích lũy hoặc đã liên kết tài khoản đăng nhập.
-- ----------------------------------------------------------------------------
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


-- ############################################################################
-- MỤC 2.3. THỦ TỤC TRUY VẤN
-- Thủ tục 1: sp_TraCuuKhachHang · Người viết: Đào Huy Phong
-- Thủ tục 2: sp_ThongKeDoanhThu · Người viết: Phạm Phúc Khang
-- ############################################################################

-- ----------------------------------------------------------------------------
-- sp_TraCuuKhachHang  (mục 2.3, thủ tục 1; người viết: Đào Huy Phong)
--   Tra cứu khách hàng cho màn hình danh sách (liên quan bảng KHACH_HANG của mục 2.1).
--   Liên kết 4 bảng KHACH_HANG, KHACH_HANG_SDT, HOI_VIEN, HANG_THANH_VIEN.
--   WHERE theo tham số: từ khóa (họ tên hoặc số điện thoại), giới tính, loại khách ('HoiVien' | 'VangLai'), hạng.
--   ORDER BY theo cột ('Ten' | 'MaKH' | 'DiemTichLuy' | 'NgaySinh') và chiều ('ASC' | 'DESC') người dùng chọn.
-- ----------------------------------------------------------------------------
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

-- ----------------------------------------------------------------------------
-- sp_ThongKeDoanhThu  (mục 2.3, thủ tục 2; người viết: Phạm Phúc Khang)
--   Thống kê doanh thu thực thu theo ngày cho màn hình Doanh thu.
--   Liên kết 3 bảng GIAO_DICH_THANH_TOAN, HOA_DON, PHIEN_CHOI; chỉ tính giao dịch 'Thành công'.
--   WHERE: ngày thanh toán trong [@TuNgay, @DenNgay]; GROUP BY ngày với COUNT, SUM;
--   HAVING: tổng doanh thu ngày >= @DoanhThuToiThieu; ORDER BY ngày mới nhất trước.
--   Mã lỗi: 50571 khoảng ngày không hợp lệ, 50572 doanh thu tối thiểu không hợp lệ.
-- ----------------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.sp_ThongKeDoanhThu
    @TuNgay DATE,
    @DenNgay DATE,
    @DoanhThuToiThieu DECIMAL(18,2) = 0
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiem tra khoang ngay
    IF @TuNgay IS NULL
       OR @DenNgay IS NULL
       OR @TuNgay > @DenNgay
       OR @DenNgay = '9999-12-31'
    BEGIN
        THROW 50571,
              N'Khoảng thời gian thống kê không hợp lệ.',
              1;
    END;

    -- Kiem tra doanh thu toi thieu
    IF @DoanhThuToiThieu IS NULL
       OR @DoanhThuToiThieu < 0
    BEGIN
        THROW 50572,
              N'Doanh thu tối thiểu không hợp lệ.',
              1;
    END;

    -- Thong ke doanh thu theo ngay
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


-- ############################################################################
-- THỦ TỤC PHỤ TRỢ ỨNG DỤNG (không thuộc các mục được chấm)
-- Ứng dụng không tự viết câu SQL nên mọi dữ liệu hiển thị đều lấy qua thủ tục.
-- ############################################################################

-- ----------------------------------------------------------------------------
-- sp_DanhSachNhanVien  (người viết: Trần Duy Nhân)
--   Danh sách nhân viên cho trang Nhân viên của khung ứng dụng: tìm theo họ tên hoặc số điện thoại,
--   lọc theo chức vụ, tình trạng làm việc, sắp xếp theo mã, họ tên hoặc ngày vào làm.
-- ----------------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.sp_DanhSachNhanVien
    @TuKhoa    NVARCHAR(50) = NULL,       -- tìm trong họ tên hoặc số điện thoại
    @ChucVu    NVARCHAR(20) = NULL,
    @TinhTrang NVARCHAR(20) = NULL,
    @SapXep    NVARCHAR(20) = N'MaNV',    -- MaNV | HoTen | NgayVaoLam
    @Giam      BIT = 0                    -- 1: sắp xếp giảm dần
AS
BEGIN
    SET NOCOUNT ON;

    SELECT nv.MaNV,
           CONCAT_WS(N' ', nv.Ho, nv.TenDem, nv.Ten) AS HoTen,
           nv.ChucVu,
           nv.SoDienThoai,
           nv.NgayVaoLam,
           nv.TinhTrangLamViec,
           -- tuổi không lưu cột mà tính từ ngày sinh
           DATEDIFF(YEAR, nv.NgaySinh, GETDATE())
             - CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, nv.NgaySinh, GETDATE()), nv.NgaySinh)
                         > CONVERT(DATE, GETDATE()) THEN 1 ELSE 0 END AS Tuoi,
           CASE WHEN tt.MaNV IS NOT NULL THEN N'Toàn thời gian' ELSE N'Bán thời gian' END AS HinhThuc,
           tk.TenDangNhap,
           tk.TrangThai AS TrangThaiTaiKhoan,
           CONCAT_WS(N' ', gs.Ho, gs.TenDem, gs.Ten) AS NguoiGiamSat
    FROM dbo.NHAN_VIEN nv
    JOIN dbo.TAI_KHOAN tk ON tk.MaTK = nv.MaTK
    LEFT JOIN dbo.NV_TOAN_THOI_GIAN tt ON tt.MaNV = nv.MaNV
    LEFT JOIN dbo.NHAN_VIEN gs ON gs.MaNV = nv.MaNVGiamSat
    WHERE (@TuKhoa IS NULL
           OR CONCAT_WS(N' ', nv.Ho, nv.TenDem, nv.Ten) LIKE N'%' + @TuKhoa + N'%'
           OR nv.SoDienThoai LIKE N'%' + @TuKhoa + N'%')
      AND (@ChucVu IS NULL OR nv.ChucVu = @ChucVu)
      AND (@TinhTrang IS NULL OR nv.TinhTrangLamViec = @TinhTrang)
    ORDER BY
        CASE WHEN @SapXep = N'HoTen' AND @Giam = 0 THEN nv.Ten END ASC,
        CASE WHEN @SapXep = N'HoTen' AND @Giam = 1 THEN nv.Ten END DESC,
        CASE WHEN @SapXep = N'NgayVaoLam' AND @Giam = 0 THEN nv.NgayVaoLam END ASC,
        CASE WHEN @SapXep = N'NgayVaoLam' AND @Giam = 1 THEN nv.NgayVaoLam END DESC,
        CASE WHEN @SapXep = N'MaNV' AND @Giam = 1 THEN nv.MaNV END DESC,
        nv.MaNV;
END
GO

-- ----------------------------------------------------------------------------
-- sp_DanhSachLoaiBan  (người viết: Hoàng Phạm Tiến Thành)
--   Danh sách loại bàn kèm tổng số bàn cho ô chọn của màn hình Bàn trống.
-- ----------------------------------------------------------------------------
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

-- ----------------------------------------------------------------------------
-- sp_ChiTietBanTheoKhungGio  (người viết: Hoàng Phạm Tiến Thành)
--   Trạng thái khả dụng của từng bàn thuộc @MaLoaiBan trong [@GioBatDau, @GioKetThuc), cùng điều kiện với
--   fn_DemBanTrong; hiển thị bên dưới kết quả đếm của màn hình Bàn trống.
--   Mã lỗi: 50310 thời gian không hợp lệ, 50311 không có loại bàn.
-- ----------------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.sp_ChiTietBanTheoKhungGio
    @MaLoaiBan  INT,
    @GioBatDau  DATETIME2(0),
    @GioKetThuc DATETIME2(0)
AS
BEGIN
    SET NOCOUNT ON;

    IF @GioBatDau IS NULL OR @GioKetThuc IS NULL OR @GioKetThuc <= @GioBatDau
        THROW 50310, N'Thời gian tra cứu không hợp lệ: giờ kết thúc phải sau giờ bắt đầu.', 1;

    IF @MaLoaiBan IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.LOAI_BAN WHERE MaLoaiBan = @MaLoaiBan)
        THROW 50311, N'Không tìm thấy loại bàn cần tra cứu.', 1;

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


-- ############################################################################
-- THỦ TỤC THÊM · Người viết: Đào Huy Phong
-- ############################################################################

-- ----------------------------------------------------------------------------
-- sp_ThongKeChiTieuKhachHang
--   Thống kê chi tiêu khách hàng: liên kết KHACH_HANG, HOI_VIEN, HANG_THANH_VIEN, PHIEN_CHOI, HOA_DON;
--   COUNT, SUM, AVG, MAX; có WHERE, GROUP BY, HAVING, ORDER BY.
-- ----------------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.sp_ThongKeChiTieuKhachHang
    @TuNgay                 DATE            = NULL,
    @DenNgay                DATE            = NULL,
    @MaHang                 INT             = NULL,
    @SoLuotChoiToiThieu     INT             = 0,
    @TongChiTieuToiThieu    DECIMAL(18, 2)  = 0.00
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        kh.MaKH,
        CONCAT_WS(N' ', kh.Ho, kh.TenDem, kh.Ten) AS HoTen,
        kh.GioiTinh,
        ISNULL(htv.TenHang, N'Khách vãng lai') AS TenHang,
        ISNULL(hv.DiemTichLuy, 0) AS DiemTichLuy,
        COUNT(pc.MaPhien) AS SoLuotChoi,
        ISNULL(SUM(DATEDIFF(MINUTE, pc.GioBatDau, ISNULL(pc.GioKetThuc, pc.GioBatDau))), 0) AS TongPhutChoi,
        ISNULL(SUM(hd.TongPhaiTra), 0.00) AS TongChiTieu,
        ISNULL(AVG(hd.TongPhaiTra), 0.00) AS ChiTieuTrungBinh,
        MAX(pc.GioBatDau) AS LanChoiGanNhat
    FROM dbo.KHACH_HANG AS kh
    LEFT JOIN dbo.HOI_VIEN AS hv         ON kh.MaKH = hv.MaKH
    LEFT JOIN dbo.HANG_THANH_VIEN AS htv ON hv.MaHang = htv.MaHang
    INNER JOIN dbo.PHIEN_CHOI AS pc      ON kh.MaKH = pc.MaKH
    LEFT JOIN dbo.HOA_DON AS hd          ON pc.MaPhien = hd.MaPhien AND hd.TrangThaiThanhToan = N'Đã thanh toán'
    WHERE
        (@TuNgay IS NULL OR CAST(pc.GioBatDau AS DATE) >= @TuNgay)
        AND (@DenNgay IS NULL OR CAST(pc.GioBatDau AS DATE) <= @DenNgay)
        AND (@MaHang IS NULL OR htv.MaHang = @MaHang)
    GROUP BY
        kh.MaKH,
        kh.Ho,
        kh.TenDem,
        kh.Ten,
        kh.GioiTinh,
        htv.TenHang,
        hv.DiemTichLuy
    HAVING
        COUNT(pc.MaPhien) >= @SoLuotChoiToiThieu
        AND ISNULL(SUM(hd.TongPhaiTra), 0.00) >= @TongChiTieuToiThieu
    ORDER BY
        TongChiTieu DESC,
        SoLuotChoi DESC,
        HoTen ASC;
END;
GO
