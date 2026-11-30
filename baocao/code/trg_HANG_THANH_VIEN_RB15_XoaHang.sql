CREATE OR ALTER TRIGGER dbo.trg_HANG_THANH_VIEN_RB15_XoaHang
ON dbo.HANG_THANH_VIEN
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.HOI_VIEN AS hv JOIN deleted AS d ON d.MaHang = hv.MaHang)
        THROW 50219, N'RB15 (HANG_THANH_VIEN.MaHang): Không xóa được hạng thành viên đang có hội viên.', 1;

    DELETE h
    FROM dbo.HANG_THANH_VIEN AS h
    JOIN deleted AS d ON d.MaHang = h.MaHang;
END;
GO
