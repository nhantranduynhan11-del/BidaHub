CREATE OR ALTER TRIGGER dbo.trg_BAN_RB7_ChanSuaTayTrangThai
ON dbo.BAN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TrangThai) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d            ON d.MaBan = i.MaBan
               JOIN dbo.v_TrangThaiBanSuyRa AS v ON v.MaBan = i.MaBan
               WHERE (d.MaBan IS NULL OR d.TrangThai <> i.TrangThai)
                 AND i.TrangThai IN (N'Trống', N'Đang chơi', N'Đã đặt')
                 AND i.TrangThai <> v.TrangThaiSuyRa)
        THROW 50476, N'RB7 (BAN.TrangThai): Trạng thái Trống, Đang chơi, Đã đặt do hệ thống suy ra từ đoạn sử dụng bàn và phiếu đặt bàn, không được sửa tay.', 1;
END;
GO
