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
