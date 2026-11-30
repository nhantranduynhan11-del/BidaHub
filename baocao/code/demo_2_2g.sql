-- 2.2g Trigger 2: thêm, sửa rồi xóa một dòng nhập hàng; TongTien của phiếu và số lượng tồn tự cập nhật
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @Phieu INT = (SELECT MIN(MaPhieuNhap) FROM dbo.CHI_TIET_NHAP);
    DECLARE @Hang INT = (SELECT TOP (1) mh.MaMatHang FROM dbo.MAT_HANG AS mh
                         WHERE mh.TrangThaiKinhDoanh = N'Đang bán'
                           AND NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_NHAP AS c
                                           WHERE c.MaPhieuNhap = @Phieu AND c.MaMatHang = mh.MaMatHang)
                         ORDER BY mh.MaMatHang);
    DECLARE @Tong0 DECIMAL(18,2) = (SELECT TongTien FROM dbo.PHIEU_NHAP WHERE MaPhieuNhap = @Phieu);
    DECLARE @Ton0 INT = (SELECT SoLuongTon FROM dbo.MAT_HANG WHERE MaMatHang = @Hang);

    INSERT INTO dbo.CHI_TIET_NHAP (MaPhieuNhap, MaMatHang, SoLuongNhap, DonGiaNhap) VALUES (@Phieu, @Hang, 10, 15000);
    DECLARE @Tong1 DECIMAL(18,2) = (SELECT TongTien FROM dbo.PHIEU_NHAP WHERE MaPhieuNhap = @Phieu);
    DECLARE @Ton1 INT = (SELECT SoLuongTon FROM dbo.MAT_HANG WHERE MaMatHang = @Hang);

    UPDATE dbo.CHI_TIET_NHAP SET SoLuongNhap = 20 WHERE MaPhieuNhap = @Phieu AND MaMatHang = @Hang;
    DECLARE @Tong2 DECIMAL(18,2) = (SELECT TongTien FROM dbo.PHIEU_NHAP WHERE MaPhieuNhap = @Phieu);
    DECLARE @Ton2 INT = (SELECT SoLuongTon FROM dbo.MAT_HANG WHERE MaMatHang = @Hang);

    DELETE FROM dbo.CHI_TIET_NHAP WHERE MaPhieuNhap = @Phieu AND MaMatHang = @Hang;
    DECLARE @Tong3 DECIMAL(18,2) = (SELECT TongTien FROM dbo.PHIEU_NHAP WHERE MaPhieuNhap = @Phieu);
    DECLARE @Ton3 INT = (SELECT SoLuongTon FROM dbo.MAT_HANG WHERE MaMatHang = @Hang);

    SELECT N'2.2g' AS Ca, @Phieu AS MaPhieuNhap, @Hang AS MaMatHang,
           @Tong0 AS TongTienBanDau, @Tong1 AS SauKhiThem10x15000, @Tong2 AS SauKhiSuaThanh20, @Tong3 AS SauKhiXoa,
           @Ton0 AS TonBanDau, @Ton1 AS TonSauKhiThem, @Ton2 AS TonSauKhiSua, @Ton3 AS TonSauKhiXoa;
    ROLLBACK TRANSACTION;
    DECLARE @Dat BIT = CASE WHEN @Tong1 = @Tong0 + 150000 AND @Tong2 = @Tong0 + 300000 AND @Tong3 = @Tong0
                             AND @Ton1 = @Ton0 + 10 AND @Ton2 = @Ton0 + 20 AND @Ton3 = @Ton0 THEN 1 ELSE 0 END;
    DECLARE @ChiTiet NVARCHAR(400) = CONCAT(N'TongTien ', @Tong0, N' -> ', @Tong1, N' -> ', @Tong2, N' -> ', @Tong3,
                                            N'; tồn ', @Ton0, N' -> ', @Ton1, N' -> ', @Ton2, N' -> ', @Ton3);
    EXEC #KiemTra N'2.2g thêm, sửa, xóa dòng nhập: TongTien và tồn kho tự tính lại', @Dat, @ChiTiet;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT  2.2g bị chặn nhầm  ->  ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
GO
