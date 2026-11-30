CREATE OR ALTER TRIGGER dbo.trg_DONG_GOI_MON_RB10_CapNhatTonKho
ON dbo.DONG_GOI_MON
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @BienDong TABLE (MaMatHang INT PRIMARY KEY, SoLuongChenhLech INT NOT NULL);
    INSERT INTO @BienDong (MaMatHang, SoLuongChenhLech)
    SELECT x.MaMatHang, SUM(x.ChenhLech)
    FROM (
        SELECT i.MaMatHang, -i.SoLuong AS ChenhLech             -- dòng mới: trừ kho
        FROM inserted AS i
        LEFT JOIN deleted AS d ON d.MaPhien = i.MaPhien AND d.SoThuTuDong = i.SoThuTuDong
        WHERE d.MaPhien IS NULL AND i.TrangThaiPhucVu <> N'Đã hủy'
        UNION ALL
        SELECT i.MaMatHang, i.SoLuong                           -- dòng chuyển sang 'Đã hủy': hoàn kho
        FROM inserted AS i
        JOIN deleted AS d ON d.MaPhien = i.MaPhien AND d.SoThuTuDong = i.SoThuTuDong
        WHERE d.TrangThaiPhucVu = N'Chờ chế biến' AND i.TrangThaiPhucVu = N'Đã hủy'
    ) AS x
    GROUP BY x.MaMatHang
    HAVING SUM(x.ChenhLech) <> 0;

    IF EXISTS (SELECT 1
               FROM dbo.MAT_HANG AS mh WITH (UPDLOCK, HOLDLOCK)
               JOIN @BienDong AS bd ON bd.MaMatHang = mh.MaMatHang
               WHERE mh.SoLuongTon + bd.SoLuongChenhLech < 0)
        THROW 50408, N'RB10 (MAT_HANG.SoLuongTon): Số lượng tồn của mặt hàng không đủ cho dòng gọi món.', 1;

    UPDATE mh
    SET mh.SoLuongTon = mh.SoLuongTon + bd.SoLuongChenhLech
    FROM dbo.MAT_HANG AS mh
    JOIN @BienDong AS bd ON bd.MaMatHang = mh.MaMatHang;
END;
GO
