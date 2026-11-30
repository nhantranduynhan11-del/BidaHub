CREATE OR ALTER VIEW dbo.v_TrangThaiBanSuyRa
AS
SELECT b.MaBan,
       CASE
           WHEN EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d
                        WHERE d.MaBan = b.MaBan AND d.GioKetThucDung IS NULL) THEN N'Đang chơi'
           WHEN EXISTS (SELECT 1 FROM dbo.GIU_BAN AS g
                        JOIN dbo.PHIEU_DAT_BAN AS pd ON pd.MaDatBan = g.MaDatBan
                        WHERE g.MaBan = b.MaBan AND pd.TrangThai = N'Đã xác nhận') THEN N'Đã đặt'
           ELSE N'Trống'
       END AS TrangThaiSuyRa
FROM dbo.BAN AS b;
GO
