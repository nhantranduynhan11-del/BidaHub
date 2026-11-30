CREATE OR ALTER TRIGGER dbo.trg_BAN_RB5_BaoTriBanDangGiu
ON dbo.BAN
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TrangThai) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.GIU_BAN AS g       ON g.MaBan = i.MaBan
               JOIN dbo.PHIEU_DAT_BAN AS p ON p.MaDatBan = g.MaDatBan
               WHERE i.TrangThai IN (N'Đang bảo trì', N'Ngưng sử dụng')
                 AND p.TrangThai = N'Đã xác nhận')
        THROW 50304, N'RB5 (BAN.TrangThai): Bàn đang được giữ cho phiếu đã xác nhận không được chuyển sang bảo trì hoặc ngưng sử dụng.', 1;
END;
GO
