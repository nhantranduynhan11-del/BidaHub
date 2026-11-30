-- 2.2f Trigger 1: thao tác hợp lệ đi qua được: thêm nhân viên mới theo thứ tự tài khoản -> nhân viên -> vai trò
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @MaTK INT, @MaNV INT;
    INSERT INTO dbo.TAI_KHOAN (TenDangNhap, MatKhau, Email)
    VALUES (N'thungan.moi', '5e884898da28047151d0e56f8dc6292773603d0d6aabbdd62a11ef721d1542d8', N'thungan.moi@bidahub.vn');
    SET @MaTK = SCOPE_IDENTITY();
    INSERT INTO dbo.NHAN_VIEN (Ho, TenDem, Ten, NgaySinh, GioiTinh, SoNha, Duong, PhuongXa, QuanHuyen, TinhThanhPho,
                               SoDienThoai, ChucVu, NgayVaoLam, MaTK, MaNVGiamSat)
    VALUES (N'Lê', N'Thị', N'Mới', '2003-05-10', N'Nữ', N'12', N'Lý Thường Kiệt', N'Phường 14', N'Quận 10', N'TP. Hồ Chí Minh',
            '0912345678', N'Thu ngân', '2025-11-01', @MaTK, 1);
    SET @MaNV = SCOPE_IDENTITY();
    INSERT INTO dbo.DUOC_CAP (MaTK, MaVaiTro) SELECT @MaTK, MaVaiTro FROM dbo.VAI_TRO WHERE TenVaiTro = N'Thu ngân';
    SELECT N'2.2f' AS Ca, nv.MaNV, nv.ChucVu, tk.TenDangNhap, vt.TenVaiTro
    FROM dbo.NHAN_VIEN AS nv
    JOIN dbo.TAI_KHOAN AS tk ON tk.MaTK = nv.MaTK
    JOIN dbo.DUOC_CAP AS dc  ON dc.MaTK = tk.MaTK
    JOIN dbo.VAI_TRO AS vt   ON vt.MaVaiTro = dc.MaVaiTro
    WHERE nv.MaNV = @MaNV;
    DECLARE @CoVaiTro INT = (SELECT COUNT(*) FROM dbo.DUOC_CAP WHERE MaTK = @MaTK);
    ROLLBACK TRANSACTION;
    DECLARE @Dat BIT = CASE WHEN @CoVaiTro = 1 THEN 1 ELSE 0 END;
    EXEC #KiemTra N'2.2f thêm nhân viên mới kèm tài khoản và vai trò Thu ngân', @Dat, N'trigger không chặn nhầm; ROLLBACK';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT  2.2f bị chặn nhầm  ->  ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
GO
