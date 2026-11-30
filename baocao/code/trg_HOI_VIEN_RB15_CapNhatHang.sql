CREATE OR ALTER TRIGGER dbo.trg_HOI_VIEN_RB15_CapNhatHang
ON dbo.HOI_VIEN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT (UPDATE(DiemTichLuy) OR UPDATE(MaHang)) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               WHERE NOT EXISTS (SELECT 1 FROM dbo.HANG_THANH_VIEN AS h WHERE h.DiemToiThieu <= i.DiemTichLuy))
        THROW 50218, N'RB15 (HOI_VIEN.DiemTichLuy): Không có hạng thành viên nào phù hợp với điểm tích lũy của hội viên.', 1;

    WITH HangChuan AS (
        SELECT i.MaKH,
               (SELECT TOP (1) h.MaHang
                FROM dbo.HANG_THANH_VIEN AS h
                WHERE h.DiemToiThieu <= i.DiemTichLuy
                ORDER BY h.DiemToiThieu DESC) AS MaHangChuan
        FROM inserted AS i
    )
    UPDATE hv
    SET hv.MaHang = hc.MaHangChuan
    FROM dbo.HOI_VIEN AS hv
    JOIN HangChuan AS hc ON hc.MaKH = hv.MaKH
    WHERE hv.MaHang <> hc.MaHangChuan;
END;
GO
