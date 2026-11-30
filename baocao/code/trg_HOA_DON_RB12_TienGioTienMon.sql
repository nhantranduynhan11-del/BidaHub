CREATE OR ALTER TRIGGER dbo.trg_HOA_DON_RB12_TienGioTienMon
ON dbo.HOA_DON
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               OUTER APPLY (SELECT CAST(ROUND(COALESCE(SUM(d.TienGio), 0), 0) AS DECIMAL(18,2)) AS TongTienGio
                            FROM dbo.DOAN_SU_DUNG_BAN AS d
                            WHERE d.MaPhien = i.MaPhien) AS tg
               WHERE i.TienGioChoi <> tg.TongTienGio)
        THROW 50525, N'RB12 (HOA_DON.TienGioChoi): Tiền giờ chơi phải bằng tổng tiền giờ các đoạn sử dụng bàn đã làm tròn.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               OUTER APPLY (SELECT COALESCE(SUM(gm.ThanhTien), 0) AS TongTienMon
                            FROM dbo.DONG_GOI_MON AS gm
                            WHERE gm.MaPhien = i.MaPhien AND gm.TrangThaiPhucVu <> N'Đã hủy') AS tm
               WHERE i.TienMon <> tm.TongTienMon)
        THROW 50526, N'RB12 (HOA_DON.TienMon): Tiền món phải bằng tổng thành tiền các dòng gọi món chưa hủy.', 1;
END;
GO
