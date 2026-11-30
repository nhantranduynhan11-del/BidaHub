CREATE OR ALTER TRIGGER dbo.trg_KHUNG_GIA_RB4_KhongChongLan
ON dbo.KHUNG_GIA
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.KHUNG_GIA AS k ON k.MaLoaiBan = i.MaLoaiBan
                                      AND k.LoaiNgayApDung = i.LoaiNgayApDung
                                      AND k.SoThuTuKhung <> i.SoThuTuKhung
               WHERE i.GioBatDau < k.GioKetThuc
                 AND k.GioBatDau < i.GioKetThuc)
        THROW 50301, N'RB4 (KHUNG_GIA.GioBatDau): Khung giá bị chồng giờ với một khung khác cùng loại bàn và cùng loại ngày áp dụng.', 1;
END;
GO
