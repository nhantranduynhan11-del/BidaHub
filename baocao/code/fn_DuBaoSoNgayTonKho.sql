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
