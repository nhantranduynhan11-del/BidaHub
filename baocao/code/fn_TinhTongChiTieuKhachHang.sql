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
