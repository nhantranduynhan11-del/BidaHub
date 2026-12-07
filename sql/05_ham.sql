USE BidaHub;
GO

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

CREATE OR ALTER FUNCTION dbo.fn_DemBanTrong
(
    @MaLoaiBan  INT,
    @GioBatDau  DATETIME2(0),
    @GioKetThuc DATETIME2(0)
)
RETURNS INT
AS
BEGIN
    IF @GioBatDau IS NULL OR @GioKetThuc IS NULL OR @GioKetThuc <= @GioBatDau
        RETURN -1;

    IF @MaLoaiBan IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.LOAI_BAN WHERE MaLoaiBan = @MaLoaiBan)
        RETURN -2;

    DECLARE @SoBanTrong INT = 0;
    DECLARE @MaBan      INT;
    DECLARE @TrangThai  NVARCHAR(30);

    DECLARE cur_BanTheoLoai CURSOR LOCAL FAST_FORWARD FOR
        SELECT MaBan, TrangThai
        FROM dbo.BAN
        WHERE MaLoaiBan = @MaLoaiBan
        ORDER BY MaBan;

    OPEN cur_BanTheoLoai;
    FETCH NEXT FROM cur_BanTheoLoai INTO @MaBan, @TrangThai;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        IF @TrangThai NOT IN (N'Đang bảo trì', N'Ngưng sử dụng')
        BEGIN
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
