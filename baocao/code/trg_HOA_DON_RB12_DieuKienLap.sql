CREATE OR ALTER TRIGGER dbo.trg_HOA_DON_RB12_DieuKienLap
ON dbo.HOA_DON
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.PHIEN_CHOI AS p ON p.MaPhien = i.MaPhien
               WHERE p.GioKetThuc IS NULL OR p.TrangThai NOT IN (N'Đã kết thúc', N'Đã thanh toán'))
        THROW 50521, N'RB12 (HOA_DON.MaPhien): Chỉ được lập hóa đơn cho phiên đã kết thúc.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               WHERE NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = i.MaPhien)
                  OR EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d
                             WHERE d.MaPhien = i.MaPhien AND d.GioKetThucDung IS NULL))
        THROW 50521, N'RB12 (HOA_DON.MaPhien): Phiên chưa có đoạn sử dụng bàn hoặc còn đoạn chưa đóng, chưa lập hóa đơn được.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d   ON d.MaHoaDon = i.MaHoaDon
               JOIN dbo.NHAN_VIEN AS nv ON nv.MaNV = i.MaNVLap
               WHERE (d.MaHoaDon IS NULL OR d.MaNVLap <> i.MaNVLap)
                 AND nv.ChucVu NOT IN (N'Thu ngân', N'Quản lý'))
        THROW 50522, N'RB12 (HOA_DON.MaNVLap): Người lập hóa đơn phải có chức vụ Thu ngân hoặc Quản lý.', 1;
END;
GO
