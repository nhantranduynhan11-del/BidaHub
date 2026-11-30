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
