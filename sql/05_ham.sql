-- ============================================================================
-- sql/05_ham.sql: toàn bộ hàm của BidaHub.
--
--   Mục            Hàm                                                     Người viết
--   2.4 hàm 1      fn_DuBaoSoNgayTonKho                                    Nguyễn Tiến Dũng
--   2.4 hàm 2      fn_DemBanTrong                                          Hoàng Phạm Tiến Thành
--   Hàm thêm       fn_XacDinhHangThanhVien, fn_TinhTongChiTieuKhachHang     Đào Huy Phong
--
-- Hàm không dùng được THROW nên khi tham số sai thì trả mã âm; app/ma_loi.py (MA_AM) đổi mã âm thành câu
-- thông báo. Hàm fn_NhanVienDangHoatDong dùng cho trigger RB2 nằm ở 03_trigger.sql.
-- ============================================================================
USE BidaHub;
GO

-- ############################################################################
-- MỤC 2.4. HÀM
-- Hàm 1: fn_DuBaoSoNgayTonKho · Người viết: Nguyễn Tiến Dũng
-- Hàm 2: fn_DemBanTrong · Người viết: Hoàng Phạm Tiến Thành
-- ############################################################################

-- ----------------------------------------------------------------------------
-- fn_DuBaoSoNgayTonKho  (mục 2.4, hàm 1; người viết: Nguyễn Tiến Dũng)
--   Dự báo số ngày còn bán được của một mặt hàng = SoLuongTon / lượng bán trung bình mỗi ngày.
--   Lượng bán lấy từ DONG_GOI_MON (bỏ dòng 'Đã hủy') trong @SoNgayXet ngày kết thúc tại @NgayThamChieu;
--   con trỏ duyệt tổng số lượng bán theo từng ngày, ngày không bán tính là 0 nên chia cho @SoNgayXet.
--   Tham số: @MaMatHang mặt hàng cần dự báo; @SoNgayXet từ 1 đến 365 (gợi ý 7);
--            @NgayThamChieu ngày cuối kỳ xét, NULL thì lấy ngày gọi món mới nhất trong CSDL.
--   Kết quả: số ngày dự báo (làm tròn 1 chữ số thập phân), 0 khi đã hết hàng.
--   Mã âm: -1 mặt hàng NULL hoặc không tồn tại; -2 số ngày xét NULL hoặc ngoài 1-365;
--          -3 mặt hàng đã ngừng bán; -4 không có dòng gọi món nào trong kỳ xét.
-- ----------------------------------------------------------------------------
CREATE OR ALTER FUNCTION dbo.fn_DuBaoSoNgayTonKho
(
    @MaMatHang      INT,
    @SoNgayXet      INT,
    @NgayThamChieu  DATE
)
RETURNS DECIMAL(18,1)
AS
BEGIN
    IF @MaMatHang IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.MAT_HANG WHERE MaMatHang = @MaMatHang)
        RETURN -1;

    IF @SoNgayXet IS NULL OR @SoNgayXet < 1 OR @SoNgayXet > 365
        RETURN -2;

    DECLARE @SoLuongTon INT, @TrangThai NVARCHAR(50);
    SELECT @SoLuongTon = SoLuongTon, @TrangThai = TrangThaiKinhDoanh
    FROM dbo.MAT_HANG
    WHERE MaMatHang = @MaMatHang;

    IF @TrangThai = N'Ngừng bán'
        RETURN -3;

    IF @NgayThamChieu IS NULL
        SELECT @NgayThamChieu = MAX(CAST(ThoiDiemGoi AS DATE))
        FROM dbo.DONG_GOI_MON
        WHERE TrangThaiPhucVu <> N'Đã hủy';

    IF @NgayThamChieu IS NULL
        RETURN -4;

    DECLARE @TuNgay DATE = DATEADD(DAY, 1 - @SoNgayXet, @NgayThamChieu);
    DECLARE @TongBan BIGINT = 0, @SoLuongNgay INT;

    DECLARE cur_BanTheoNgay CURSOR LOCAL FAST_FORWARD FOR
        SELECT SUM(SoLuong)
        FROM dbo.DONG_GOI_MON
        WHERE MaMatHang = @MaMatHang
          AND TrangThaiPhucVu <> N'Đã hủy'
          AND CAST(ThoiDiemGoi AS DATE) BETWEEN @TuNgay AND @NgayThamChieu
        GROUP BY CAST(ThoiDiemGoi AS DATE)
        ORDER BY CAST(ThoiDiemGoi AS DATE);

    OPEN cur_BanTheoNgay;
    FETCH NEXT FROM cur_BanTheoNgay INTO @SoLuongNgay;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        IF @SoLuongNgay > 0
            SET @TongBan = @TongBan + @SoLuongNgay;

        FETCH NEXT FROM cur_BanTheoNgay INTO @SoLuongNgay;
    END;

    CLOSE cur_BanTheoNgay;
    DEALLOCATE cur_BanTheoNgay;

    IF @TongBan = 0
        RETURN -4;

    IF @SoLuongTon = 0
        RETURN 0;

    RETURN ROUND(CAST(@SoLuongTon AS DECIMAL(18,6)) * @SoNgayXet / @TongBan, 1);
END;
GO

-- ----------------------------------------------------------------------------
-- fn_DemBanTrong  (mục 2.4, hàm 2; người viết: Hoàng Phạm Tiến Thành)
--   Đếm số bàn còn trống của loại bàn @MaLoaiBan trong khoảng giờ dự kiến [@GioBatDau, @GioKetThuc).
--   Con trỏ duyệt từng bàn thuộc loại bàn (bỏ qua bàn 'Đang bảo trì', 'Ngưng sử dụng'); bàn được tính là trống
--   khi không có đoạn sử dụng bàn chồng giờ (đoạn đang mở coi như kéo dài vô hạn) và không bị phiếu
--   'Đã xác nhận' giữ chồng giờ.
--   Mã âm: -1 thời gian NULL hoặc giờ kết thúc không sau giờ bắt đầu; -2 loại bàn NULL hoặc không tồn tại.
-- ----------------------------------------------------------------------------
CREATE OR ALTER FUNCTION dbo.fn_DemBanTrong
(
    @MaLoaiBan  INT,
    @GioBatDau  DATETIME2(0),
    @GioKetThuc DATETIME2(0)
)
RETURNS INT
AS
BEGIN
    -- Kiểm tra khoảng thời gian hợp lệ
    IF @GioBatDau IS NULL OR @GioKetThuc IS NULL OR @GioKetThuc <= @GioBatDau
        RETURN -1;

    -- Kiểm tra loại bàn tồn tại
    IF @MaLoaiBan IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.LOAI_BAN WHERE MaLoaiBan = @MaLoaiBan)
        RETURN -2;

    DECLARE @SoBanTrong INT = 0;
    DECLARE @MaBan      INT;
    DECLARE @TrangThai  NVARCHAR(30);

    -- Dùng CURSOR duyệt từng bàn thuộc loại bàn cần tra cứu
    DECLARE cur_BanTheoLoai CURSOR LOCAL FAST_FORWARD FOR
        SELECT MaBan, TrangThai
        FROM dbo.BAN
        WHERE MaLoaiBan = @MaLoaiBan
        ORDER BY MaBan;

    OPEN cur_BanTheoLoai;
    FETCH NEXT FROM cur_BanTheoLoai INTO @MaBan, @TrangThai;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- Bỏ qua bàn đang bảo trì hoặc ngưng sử dụng
        IF @TrangThai NOT IN (N'Đang bảo trì', N'Ngưng sử dụng')
        BEGIN
            -- Kiểm tra bàn không bị kẹt bởi đoạn sử dụng bàn và phiếu đặt bàn Đã xác nhận
            IF NOT EXISTS (
                SELECT 1
                FROM dbo.DOAN_SU_DUNG_BAN AS d
                WHERE d.MaBan = @MaBan
                  AND d.GioBatDauDung < @GioKetThuc
                  AND @GioBatDau < ISNULL(d.GioKetThucDung, CAST('9999-12-31 23:59:59' AS DATETIME2(0)))
            )
            AND NOT EXISTS (
                SELECT 1
                FROM dbo.GIU_BAN AS g
                JOIN dbo.PHIEU_DAT_BAN AS p ON p.MaDatBan = g.MaDatBan
                WHERE g.MaBan = @MaBan
                  AND p.TrangThai = N'Đã xác nhận'
                  AND p.GioBatDauDuKien < @GioKetThuc
                  AND @GioBatDau < p.GioKetThucDuKien
            )
            BEGIN
                SET @SoBanTrong = @SoBanTrong + 1;
            END
        END

        FETCH NEXT FROM cur_BanTheoLoai INTO @MaBan, @TrangThai;
    END;

    CLOSE cur_BanTheoLoai;
    DEALLOCATE cur_BanTheoLoai;

    RETURN @SoBanTrong;
END;
GO


-- ############################################################################
-- HÀM THÊM · Người viết: Đào Huy Phong
-- ############################################################################

-- ----------------------------------------------------------------------------
-- fn_XacDinhHangThanhVien
--   Xác định mã hạng thành viên ứng với số điểm tích lũy (RB15: hạng có điểm tối thiểu lớn nhất không vượt
--   điểm tích lũy). Con trỏ duyệt HANG_THANH_VIEN, vòng lặp WHILE, điều kiện IF.
--   Trả NULL khi @DiemTichLuy NULL hoặc âm.
-- ----------------------------------------------------------------------------
CREATE OR ALTER FUNCTION dbo.fn_XacDinhHangThanhVien (
    @DiemTichLuy INT
)
RETURNS INT
AS
BEGIN
    -- 1. Kiểm tra tham số đầu vào
    IF @DiemTichLuy IS NULL OR @DiemTichLuy < 0
        RETURN NULL;

    DECLARE @KetQuaMaHang INT = NULL;
    DECLARE @MaHangCur INT;
    DECLARE @DiemToiThieuCur INT;

    -- 2. Khai báo con trỏ duyệt qua các hạng sắp xếp theo điểm tối thiểu giảm dần
    DECLARE cur_Hang CURSOR LOCAL FAST_FORWARD FOR
        SELECT MaHang, DiemToiThieu
        FROM dbo.HANG_THANH_VIEN
        ORDER BY DiemToiThieu DESC;

    OPEN cur_Hang;
    FETCH NEXT FROM cur_Hang INTO @MaHangCur, @DiemToiThieuCur;

    -- 3. Vòng lặp duyệt qua các bản ghi
    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- Kiểm tra điều kiện: Hạng đầu tiên (có điểm tối thiểu lớn nhất) mà <= DiemTichLuy
        IF @DiemTichLuy >= @DiemToiThieuCur
        BEGIN
            SET @KetQuaMaHang = @MaHangCur;
            BREAK; -- Đã tìm được hạng chuẩn cao nhất thỏa mãn
        END

        FETCH NEXT FROM cur_Hang INTO @MaHangCur, @DiemToiThieuCur;
    END

    -- 4. Đóng và giải phóng con trỏ
    CLOSE cur_Hang;
    DEALLOCATE cur_Hang;

    RETURN @KetQuaMaHang;
END;
GO

-- ----------------------------------------------------------------------------
-- fn_TinhTongChiTieuKhachHang
--   Tổng số tiền khách hàng đã thanh toán: con trỏ duyệt các hóa đơn đã thanh toán thuộc các phiên của khách,
--   vòng lặp WHILE cộng dồn, IF kiểm tra giá trị. Trả -1 khi @MaKH NULL hoặc không tồn tại.
-- ----------------------------------------------------------------------------
CREATE OR ALTER FUNCTION dbo.fn_TinhTongChiTieuKhachHang (
    @MaKH INT
)
RETURNS DECIMAL(18, 2)
AS
BEGIN
    -- 1. Kiểm tra tham số đầu vào
    IF @MaKH IS NULL OR @MaKH <= 0
        RETURN -1.00;

    IF NOT EXISTS (SELECT 1 FROM dbo.KHACH_HANG WHERE MaKH = @MaKH)
        RETURN -1.00;

    DECLARE @TongChiTieu DECIMAL(18, 2) = 0.00;
    DECLARE @TienHoaDon DECIMAL(18, 2);

    -- 2. Khai báo con trỏ duyệt qua các hóa đơn đã thanh toán của khách hàng
    DECLARE cur_HoaDonKhach CURSOR LOCAL FAST_FORWARD FOR
        SELECT hd.TongPhaiTra
        FROM dbo.HOA_DON hd
        INNER JOIN dbo.PHIEN_CHOI pc ON hd.MaPhien = pc.MaPhien
        WHERE pc.MaKH = @MaKH 
          AND hd.TrangThaiThanhToan = N'Đã thanh toán';

    OPEN cur_HoaDonKhach;
    FETCH NEXT FROM cur_HoaDonKhach INTO @TienHoaDon;

    -- 3. Vòng lặp duyệt con trỏ và tính toán tích lũy
    WHILE @@FETCH_STATUS = 0
    BEGIN
        IF @TienHoaDon IS NOT NULL AND @TienHoaDon > 0
        BEGIN
            SET @TongChiTieu = @TongChiTieu + @TienHoaDon;
        END

        FETCH NEXT FROM cur_HoaDonKhach INTO @TienHoaDon;
    END

    -- 4. Đóng và giải phóng con trỏ
    CLOSE cur_HoaDonKhach;
    DEALLOCATE cur_HoaDonKhach;

    RETURN @TongChiTieu;
END;
GO
