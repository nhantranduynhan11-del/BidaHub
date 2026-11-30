CREATE OR ALTER PROCEDURE dbo.sp_DanhSachLoaiBan
AS
BEGIN
    SET NOCOUNT ON;

    SELECT lb.MaLoaiBan,
           lb.TenLoai,
           lb.MoTa,
           COUNT(b.MaBan) AS TongSoBan
    FROM dbo.LOAI_BAN AS lb
    LEFT JOIN dbo.BAN AS b ON b.MaLoaiBan = lb.MaLoaiBan
    GROUP BY lb.MaLoaiBan, lb.TenLoai, lb.MoTa
    ORDER BY lb.MaLoaiBan;
END;
GO
