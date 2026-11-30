CREATE OR ALTER TRIGGER dbo.trg_HANG_THANH_VIEN_RB15_DongBoHang
ON dbo.HANG_THANH_VIEN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(DiemToiThieu) RETURN;

    IF EXISTS (SELECT 1
               FROM dbo.HOI_VIEN AS hv
               WHERE NOT EXISTS (SELECT 1 FROM dbo.HANG_THANH_VIEN AS h WHERE h.DiemToiThieu <= hv.DiemTichLuy))
        THROW 50218, N'RB15 (HANG_THANH_VIEN.DiemToiThieu): Sau khi đổi mốc điểm có hội viên không còn hạng thành viên phù hợp.', 1;

    WITH HangChuan AS (
        SELECT hv.MaKH,
               (SELECT TOP (1) h.MaHang
                FROM dbo.HANG_THANH_VIEN AS h
                WHERE h.DiemToiThieu <= hv.DiemTichLuy
                ORDER BY h.DiemToiThieu DESC) AS MaHangChuan
        FROM dbo.HOI_VIEN AS hv
    )
    UPDATE hv
    SET hv.MaHang = hc.MaHangChuan
    FROM dbo.HOI_VIEN AS hv
    JOIN HangChuan AS hc ON hc.MaKH = hv.MaKH
    WHERE hv.MaHang <> hc.MaHangChuan;
END;
GO
