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
