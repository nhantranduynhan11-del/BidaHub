CREATE OR ALTER TRIGGER dbo.trg_PHIEU_DAT_BAN_RB7_TrangThaiBan
ON dbo.PHIEU_DAT_BAN
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TrangThai) RETURN;

    -- Phiếu mới chưa giữ bàn nào (GIU_BAN cần phiếu có trước) nên chỉ cần xét UPDATE
    UPDATE b
    SET b.TrangThai = v.TrangThaiSuyRa
    FROM dbo.BAN AS b
    JOIN dbo.v_TrangThaiBanSuyRa AS v ON v.MaBan = b.MaBan
    WHERE b.MaBan IN (SELECT g.MaBan FROM dbo.GIU_BAN AS g JOIN inserted AS i ON i.MaDatBan = g.MaDatBan)
      AND b.TrangThai NOT IN (N'Đang bảo trì', N'Ngưng sử dụng')
      AND b.TrangThai <> v.TrangThaiSuyRa;
END;
GO
