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
