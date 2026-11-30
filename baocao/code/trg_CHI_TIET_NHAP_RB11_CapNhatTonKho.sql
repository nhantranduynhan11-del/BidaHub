CREATE OR ALTER TRIGGER dbo.trg_CHI_TIET_NHAP_RB11_CapNhatTonKho
ON dbo.CHI_TIET_NHAP
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @BienDong TABLE (MaMatHang INT PRIMARY KEY, SoLuongChenhLech BIGINT NOT NULL);
    INSERT INTO @BienDong (MaMatHang, SoLuongChenhLech)
    SELECT x.MaMatHang, SUM(x.ChenhLech)
    FROM (
        SELECT MaMatHang, CAST(SoLuongNhap AS BIGINT) AS ChenhLech FROM inserted
        UNION ALL
        SELECT MaMatHang, -CAST(SoLuongNhap AS BIGINT) FROM deleted
    ) AS x
    GROUP BY x.MaMatHang
    HAVING SUM(x.ChenhLech) <> 0;

    IF EXISTS (SELECT 1
               FROM dbo.MAT_HANG AS mh WITH (UPDLOCK, HOLDLOCK)
               JOIN @BienDong AS bd ON bd.MaMatHang = mh.MaMatHang
               WHERE CAST(mh.SoLuongTon AS BIGINT) + bd.SoLuongChenhLech < 0
                  OR CAST(mh.SoLuongTon AS BIGINT) + bd.SoLuongChenhLech > 2147483647)
        THROW 50513, N'RB11 (MAT_HANG.SoLuongTon): Thay đổi dòng nhập làm số lượng tồn của mặt hàng âm hoặc vượt giới hạn.', 1;

    UPDATE mh
    SET mh.SoLuongTon = mh.SoLuongTon + bd.SoLuongChenhLech
    FROM dbo.MAT_HANG AS mh
    JOIN @BienDong AS bd ON bd.MaMatHang = mh.MaMatHang;
END;
GO
