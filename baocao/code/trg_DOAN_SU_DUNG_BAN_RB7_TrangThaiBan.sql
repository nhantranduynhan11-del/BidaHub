CREATE OR ALTER TRIGGER dbo.trg_DOAN_SU_DUNG_BAN_RB7_TrangThaiBan
ON dbo.DOAN_SU_DUNG_BAN
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE b
    SET b.TrangThai = v.TrangThaiSuyRa
    FROM dbo.BAN AS b
    JOIN dbo.v_TrangThaiBanSuyRa AS v ON v.MaBan = b.MaBan
    WHERE b.MaBan IN (SELECT MaBan FROM inserted UNION SELECT MaBan FROM deleted)
      AND b.TrangThai NOT IN (N'Đang bảo trì', N'Ngưng sử dụng')
      AND b.TrangThai <> v.TrangThaiSuyRa;
END;
GO
