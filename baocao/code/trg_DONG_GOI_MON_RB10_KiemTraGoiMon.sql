CREATE OR ALTER TRIGGER dbo.trg_DONG_GOI_MON_RB10_KiemTraGoiMon
ON dbo.DONG_GOI_MON
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.MAT_HANG AS mh ON mh.MaMatHang = i.MaMatHang
               WHERE mh.TrangThaiKinhDoanh <> N'Đang bán')
        THROW 50401, N'RB10 (DONG_GOI_MON.MaMatHang): Chỉ được gọi mặt hàng đang bán.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.PHIEN_CHOI AS p ON p.MaPhien = i.MaPhien
               WHERE p.TrangThai <> N'Đang chơi' OR i.ThoiDiemGoi < p.GioBatDau)
        THROW 50402, N'RB10 (DONG_GOI_MON.MaPhien): Chỉ được ghi dòng gọi món trong phiên đang chơi.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.MAT_HANG AS mh ON mh.MaMatHang = i.MaMatHang
               WHERE i.DonGiaTaiThoiDiemGoi <> mh.DonGiaNiemYet)
        THROW 50403, N'RB10 (DONG_GOI_MON.DonGiaTaiThoiDiemGoi): Đơn giá tại thời điểm gọi phải bằng đơn giá niêm yết của mặt hàng.', 1;

    IF EXISTS (SELECT 1 FROM inserted WHERE TrangThaiPhucVu = N'Đã hủy')
        THROW 50404, N'RB10 (DONG_GOI_MON.TrangThaiPhucVu): Dòng gọi món mới không được ở trạng thái Đã hủy.', 1;
END;
GO
