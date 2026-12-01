-- ============================================================================
-- sql/99_demo.sql: kịch bản chung cho buổi báo cáo BTL2, đi theo thứ tự mục 2.1 - 2.4.
--
-- Cách dùng:
--   1. Dựng CSDL trước bằng sql/chay_tat_ca.sql.
--   2. Chạy cả file (F5) để xem toàn bộ; khi trình bày, bôi đen từng khối giữa hai dòng GO rồi F5.
--      Tab Messages: mỗi ca một dòng ĐẠT / KHÔNG ĐẠT. Tab Results: dữ liệu trước và sau thao tác.
--   3. Mỗi ca thay đổi dữ liệu nằm trong một giao tác rồi ROLLBACK, nên chạy bao nhiêu lần dữ liệu mẫu cũng không đổi.
--
--   Mục 2.1  Thủ tục thêm, sửa, xóa KHACH_HANG                      Đào Huy Phong
--   Mục 2.2  Trigger 1: RB1 vai trò và chủ tài khoản                 Trần Duy Nhân
--            Trigger 2: thuộc tính dẫn xuất PHIEU_NHAP.TongTien      Phạm Phúc Khang
--   Mục 2.3  Thủ tục truy vấn: sp_TraCuuKhachHang                    Đào Huy Phong
--                              sp_ThongKeDoanhThu                    Phạm Phúc Khang
--   Mục 2.4  Hàm: fn_DuBaoSoNgayTonKho                               Nguyễn Tiến Dũng
--                 fn_DemBanTrong                                     Hoàng Phạm Tiến Thành
-- ============================================================================
USE BidaHub;
GO
SET NOCOUNT ON;
GO

-- In kết quả một ca lỗi (gọi trong CATCH): ĐẠT khi mã lỗi đúng mong đợi
CREATE OR ALTER PROCEDURE #Loi @Ca NVARCHAR(200), @MaMongDoi INT
AS
    PRINT CONCAT(CASE WHEN ERROR_NUMBER() = @MaMongDoi THEN N'  ĐẠT        ' ELSE N'  KHÔNG ĐẠT  ' END,
                 @Ca, N'  ->  ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
GO
-- In kết quả một ca hợp lệ
CREATE OR ALTER PROCEDURE #KiemTra @Ca NVARCHAR(200), @Dat BIT, @ChiTiet NVARCHAR(400)
AS
    PRINT CONCAT(CASE WHEN @Dat = 1 THEN N'  ĐẠT        ' ELSE N'  KHÔNG ĐẠT  ' END, @Ca, N'  ->  ', @ChiTiet);
GO


-- ############################################################################
-- MỤC 2.1. THỦ TỤC THÊM, SỬA, XÓA KHACH_HANG (Phong, sql/04_thu_tuc.sql)
--   sp_ThemKhachHang, sp_SuaKhachHang, sp_XoaKhachHang kiểm tra dữ liệu vào và báo lỗi 50202-50212.
-- ############################################################################
PRINT N'';
PRINT N'===== MỤC 2.1. Thủ tục thêm, sửa, xóa KHACH_HANG =====';
GO

-- 2.1a Thêm khách hàng hợp lệ: MaKH tự sinh, số điện thoại lưu vào KHACH_HANG_SDT
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @Truoc INT = (SELECT COUNT(*) FROM dbo.KHACH_HANG);
    EXEC dbo.sp_ThemKhachHang N'Lý', N'Hải', N'Nam', '1997-05-15', N'Nam', '0919998877';
    DECLARE @Sau INT = (SELECT COUNT(*) FROM dbo.KHACH_HANG);
    DECLARE @CoSdt INT = (SELECT COUNT(*) FROM dbo.KHACH_HANG_SDT WHERE SoDienThoai = '0919998877');
    ROLLBACK TRANSACTION;
    DECLARE @Dat BIT = CASE WHEN @Sau = @Truoc + 1 AND @CoSdt = 1 THEN 1 ELSE 0 END;
    DECLARE @ChiTiet NVARCHAR(400) = CONCAT(N'số khách ', @Truoc, N' -> ', @Sau, N', đã lưu số điện thoại; ROLLBACK');
    EXEC #KiemTra N'2.1a thêm khách hàng hợp lệ', @Dat, @ChiTiet;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT  2.1a bị chặn nhầm  ->  ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
GO

-- 2.1b Thêm sai: họ để trống (mong đợi 50202)
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_ThemKhachHang N'   ', N'Văn', N'Bình';
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.1b lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.1b thêm khách hàng có họ để trống', 50202; END CATCH;
GO

-- 2.1c Thêm sai: số điện thoại đã thuộc khách hàng khác (0903123456 của MaKH 1, mong đợi 50208)
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_ThemKhachHang N'Lê', NULL, N'Toàn', NULL, N'Nam', '0903123456';
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.1c lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.1c thêm khách hàng trùng số điện thoại', 50208; END CATCH;
GO

-- 2.1d Sửa hợp lệ: đổi tên MaKH 1 từ "Bình" thành "Bình Minh"
BEGIN TRY
    BEGIN TRANSACTION;
    SELECT N'2.1d trước' AS Ca, MaKH, Ho, TenDem, Ten FROM dbo.KHACH_HANG WHERE MaKH = 1;
    EXEC dbo.sp_SuaKhachHang 1, N'Trần', N'Văn', N'Bình Minh', '1992-06-15', N'Nam', '0903123456';
    DECLARE @TenMoi NVARCHAR(30) = (SELECT Ten FROM dbo.KHACH_HANG WHERE MaKH = 1);
    ROLLBACK TRANSACTION;
    DECLARE @Dat BIT = CASE WHEN @TenMoi = N'Bình Minh' THEN 1 ELSE 0 END;
    DECLARE @ChiTiet NVARCHAR(400) = CONCAT(N'tên mới: ', @TenMoi, N'; ROLLBACK');
    EXEC #KiemTra N'2.1d sửa tên khách hàng MaKH 1', @Dat, @ChiTiet;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT  2.1d bị chặn nhầm  ->  ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
GO

-- 2.1e Sửa sai: mã khách hàng không tồn tại (mong đợi 50209)
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_SuaKhachHang 9999, N'Không', NULL, N'Tồn Tại';
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.1e lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.1e sửa khách hàng không tồn tại', 50209; END CATCH;
GO

-- 2.1f Xóa sai: MaKH 1 đã có phiếu đặt bàn (mong đợi 50210)
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_XoaKhachHang 1;
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.1f lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.1f xóa khách hàng đã có phiếu đặt bàn', 50210; END CATCH;
GO

-- 2.1g Xóa hợp lệ: MaKH 10 chưa phát sinh giao dịch
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_XoaKhachHang 10;
    DECLARE @ConLai INT = (SELECT COUNT(*) FROM dbo.KHACH_HANG WHERE MaKH = 10);
    ROLLBACK TRANSACTION;
    DECLARE @Dat BIT = CASE WHEN @ConLai = 0 THEN 1 ELSE 0 END;
    EXEC #KiemTra N'2.1g xóa khách hàng MaKH 10 chưa có giao dịch', @Dat, N'đã xóa; ROLLBACK';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT  2.1g bị chặn nhầm  ->  ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
GO


-- ############################################################################
-- MỤC 2.2. TRIGGER (sql/03_trigger.sql)
-- Trigger 1 (Nhân) - RB1: vai trò Quản lý chỉ cấp cho nhân viên chức vụ Quản lý, vai trò Hội viên chỉ cấp cho
--   hội viên, các vai trò khác chỉ cấp cho nhân viên; một tài khoản không thuộc đồng thời nhân viên và hội viên.
--   trg_DUOC_CAP_RB1_KiemTraVaiTro, trg_NHAN_VIEN_RB1_TaiKhoan, trg_HOI_VIEN_RB1_TaiKhoan, trg_VAI_TRO_RB1_KhongDoiTen.
-- Trigger 2 (Khang) - thuộc tính dẫn xuất PHIEU_NHAP.TongTien = SUM(SoLuongNhap * DonGiaNhap):
--   trg_CHI_TIET_NHAP_RB11_TinhTongTien tự tính lại; trg_PHIEU_NHAP_RB11_KhoaTongTien chặn sửa tay.
-- ############################################################################
PRINT N'';
PRINT N'===== MỤC 2.2. Trigger 1 (RB1) và trigger 2 (PHIEU_NHAP.TongTien) =====';
GO

-- 2.2a Trigger 1: cấp vai trò Quản lý cho tài khoản thu ngân thungan.lan (MaTK 3) (mong đợi 50101)
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.DUOC_CAP (MaTK, MaVaiTro) SELECT 3, MaVaiTro FROM dbo.VAI_TRO WHERE TenVaiTro = N'Quản lý';
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.2a lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.2a cấp vai trò Quản lý cho tài khoản thu ngân', 50101; END CATCH;
GO

-- 2.2b Trigger 1: cấp vai trò Hội viên cho tài khoản nhân viên (mong đợi 50102)
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.DUOC_CAP (MaTK, MaVaiTro) SELECT 3, MaVaiTro FROM dbo.VAI_TRO WHERE TenVaiTro = N'Hội viên';
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.2b lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.2b cấp vai trò Hội viên cho tài khoản nhân viên', 50102; END CATCH;
GO

-- 2.2c Trigger 1: cấp vai trò Thu ngân cho tài khoản hội viên tranbinh92 (MaTK 12) (mong đợi 50103)
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.DUOC_CAP (MaTK, MaVaiTro) SELECT 12, MaVaiTro FROM dbo.VAI_TRO WHERE TenVaiTro = N'Thu ngân';
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.2c lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.2c cấp vai trò Thu ngân cho tài khoản hội viên', 50103; END CATCH;
GO

-- 2.2d Trigger 1: gán tài khoản của hội viên (MaTK 12) cho nhân viên NV 5 (mong đợi 50104)
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.NHAN_VIEN SET MaTK = 12 WHERE MaNV = 5;
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.2d lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.2d gán tài khoản hội viên cho nhân viên', 50104; END CATCH;
GO

-- 2.2e Trigger 1: xóa hội viên MaKH 5 khi tài khoản hoangyen.hv vẫn còn vai trò Hội viên (mong đợi 50112)
BEGIN TRY
    BEGIN TRANSACTION;
    DELETE FROM dbo.HOI_VIEN WHERE MaKH = 5;
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.2e lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.2e xóa hội viên khi tài khoản còn vai trò Hội viên', 50112; END CATCH;
GO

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

-- 2.2g Trigger 1: hạ nhân viên NV 2 xuống Thu ngân khi tài khoản vẫn còn vai trò Quản lý (mong đợi 50105)
--      (chuyển trước cấp dưới của NV 2 sang NV 1 để ca này chỉ vi phạm RB1, không vi phạm RB3)
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.NHAN_VIEN SET MaNVGiamSat = 1 WHERE MaNVGiamSat = 2;
    UPDATE dbo.NHAN_VIEN SET ChucVu = N'Thu ngân' WHERE MaNV = 2;
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.2g lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.2g hạ chức vụ quản lý khi tài khoản còn vai trò Quản lý', 50105; END CATCH;
GO

-- 2.2h Trigger 1: gán tài khoản của nhân viên thungan.lan (MaTK 3) cho hội viên MaKH 1 (mong đợi 50106)
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.HOI_VIEN SET MaTK = 3 WHERE MaKH = 1;
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.2h lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.2h gán tài khoản nhân viên cho hội viên', 50106; END CATCH;
GO

-- 2.2i Trigger 1: đổi tên vai trò Quản lý thành Pha chế, sau khi xóa vai trò Pha chế để nhường tên (mong đợi 50113)
BEGIN TRY
    BEGIN TRANSACTION;
    DELETE dc FROM dbo.DUOC_CAP AS dc JOIN dbo.VAI_TRO AS vt ON vt.MaVaiTro = dc.MaVaiTro WHERE vt.TenVaiTro = N'Pha chế';
    DELETE FROM dbo.VAI_TRO WHERE TenVaiTro = N'Pha chế';
    UPDATE dbo.VAI_TRO SET TenVaiTro = N'Pha chế' WHERE TenVaiTro = N'Quản lý';
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.2i lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.2i đổi tên vai trò Quản lý', 50113; END CATCH;
GO

-- 2.2j Trigger 2: thêm, sửa rồi xóa một dòng nhập hàng; TongTien của phiếu tự cập nhật
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @Phieu INT = (SELECT MIN(MaPhieuNhap) FROM dbo.CHI_TIET_NHAP);
    DECLARE @Hang INT = (SELECT TOP (1) mh.MaMatHang FROM dbo.MAT_HANG AS mh
                         WHERE mh.TrangThaiKinhDoanh = N'Đang bán'
                           AND NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_NHAP AS c
                                           WHERE c.MaPhieuNhap = @Phieu AND c.MaMatHang = mh.MaMatHang)
                         ORDER BY mh.MaMatHang);
    DECLARE @Tong0 DECIMAL(18,2) = (SELECT TongTien FROM dbo.PHIEU_NHAP WHERE MaPhieuNhap = @Phieu);

    INSERT INTO dbo.CHI_TIET_NHAP (MaPhieuNhap, MaMatHang, SoLuongNhap, DonGiaNhap) VALUES (@Phieu, @Hang, 10, 15000);
    DECLARE @Tong1 DECIMAL(18,2) = (SELECT TongTien FROM dbo.PHIEU_NHAP WHERE MaPhieuNhap = @Phieu);

    UPDATE dbo.CHI_TIET_NHAP SET SoLuongNhap = 20 WHERE MaPhieuNhap = @Phieu AND MaMatHang = @Hang;
    DECLARE @Tong2 DECIMAL(18,2) = (SELECT TongTien FROM dbo.PHIEU_NHAP WHERE MaPhieuNhap = @Phieu);

    DELETE FROM dbo.CHI_TIET_NHAP WHERE MaPhieuNhap = @Phieu AND MaMatHang = @Hang;
    DECLARE @Tong3 DECIMAL(18,2) = (SELECT TongTien FROM dbo.PHIEU_NHAP WHERE MaPhieuNhap = @Phieu);

    SELECT N'2.2j' AS Ca, @Phieu AS MaPhieuNhap, @Hang AS MaMatHang,
           @Tong0 AS TongTienBanDau, @Tong1 AS SauKhiThem10x15000, @Tong2 AS SauKhiSuaThanh20, @Tong3 AS SauKhiXoa;
    ROLLBACK TRANSACTION;
    DECLARE @Dat BIT = CASE WHEN @Tong1 = @Tong0 + 150000 AND @Tong2 = @Tong0 + 300000 AND @Tong3 = @Tong0
                             THEN 1 ELSE 0 END;
    DECLARE @ChiTiet NVARCHAR(400) = CONCAT(N'TongTien ', @Tong0, N' -> ', @Tong1, N' -> ', @Tong2, N' -> ', @Tong3);
    EXEC #KiemTra N'2.2j thêm, sửa, xóa dòng nhập: TongTien tự tính lại', @Dat, @ChiTiet;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT  2.2j bị chặn nhầm  ->  ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
GO

-- 2.2k Trigger 2: chuyển một dòng nhập từ phiếu này sang phiếu khác; TongTien của cả hai phiếu được tính lại
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @PhieuCu INT, @PhieuMoi INT, @MatHang INT, @TienDong DECIMAL(18,2);
    SELECT TOP (1) @PhieuCu = c.MaPhieuNhap, @PhieuMoi = p.MaPhieuNhap, @MatHang = c.MaMatHang,
                   @TienDong = c.SoLuongNhap * c.DonGiaNhap
    FROM dbo.CHI_TIET_NHAP AS c
    CROSS JOIN dbo.PHIEU_NHAP AS p
    WHERE p.MaPhieuNhap <> c.MaPhieuNhap
      AND NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_NHAP AS x
                      WHERE x.MaPhieuNhap = p.MaPhieuNhap AND x.MaMatHang = c.MaMatHang)
    ORDER BY c.MaPhieuNhap, c.MaMatHang, p.MaPhieuNhap;
    DECLARE @CuTruoc DECIMAL(18,2)  = (SELECT TongTien FROM dbo.PHIEU_NHAP WHERE MaPhieuNhap = @PhieuCu);
    DECLARE @MoiTruoc DECIMAL(18,2) = (SELECT TongTien FROM dbo.PHIEU_NHAP WHERE MaPhieuNhap = @PhieuMoi);

    UPDATE dbo.CHI_TIET_NHAP SET MaPhieuNhap = @PhieuMoi WHERE MaPhieuNhap = @PhieuCu AND MaMatHang = @MatHang;

    DECLARE @CuSau DECIMAL(18,2)  = (SELECT TongTien FROM dbo.PHIEU_NHAP WHERE MaPhieuNhap = @PhieuCu);
    DECLARE @MoiSau DECIMAL(18,2) = (SELECT TongTien FROM dbo.PHIEU_NHAP WHERE MaPhieuNhap = @PhieuMoi);
    SELECT N'2.2k' AS Ca, @PhieuCu AS PhieuCu, @CuTruoc AS TongCuTruoc, @CuSau AS TongCuSau,
           @PhieuMoi AS PhieuMoi, @MoiTruoc AS TongMoiTruoc, @MoiSau AS TongMoiSau, @TienDong AS TienDongChuyen;
    ROLLBACK TRANSACTION;
    DECLARE @DungCa BIT = CASE WHEN @CuSau = @CuTruoc - @TienDong AND @MoiSau = @MoiTruoc + @TienDong THEN 1 ELSE 0 END;
    DECLARE @MoTa NVARCHAR(400) = CONCAT(N'phiếu ', @PhieuCu, N': ', @CuTruoc, N' -> ', @CuSau,
                                         N'; phiếu ', @PhieuMoi, N': ', @MoiTruoc, N' -> ', @MoiSau);
    EXEC #KiemTra N'2.2k chuyển dòng nhập sang phiếu khác: tổng tiền cả hai phiếu tự tính lại', @DungCa, @MoTa;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT  2.2k bị chặn nhầm  ->  ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
GO

-- 2.2l Trigger 2: sửa tay TongTien của phiếu nhập (mong đợi 50514)
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.PHIEU_NHAP SET TongTien = TongTien + 1000
    WHERE MaPhieuNhap = (SELECT MIN(MaPhieuNhap) FROM dbo.CHI_TIET_NHAP);
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.2l lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.2l sửa tay TongTien của phiếu nhập', 50514; END CATCH;
GO


-- ############################################################################
-- MỤC 2.3. THỦ TỤC TRUY VẤN
--   sp_TraCuuKhachHang (Phong): liên kết KHACH_HANG, KHACH_HANG_SDT, HOI_VIEN, HANG_THANH_VIEN; có WHERE, ORDER BY.
--   sp_ThongKeDoanhThu (Khang): liên kết GIAO_DICH_THANH_TOAN, HOA_DON, PHIEN_CHOI; có hàm tổng hợp, WHERE,
--                               GROUP BY, HAVING, ORDER BY.
-- ############################################################################
PRINT N'';
PRINT N'===== MỤC 2.3. Thủ tục truy vấn =====';
GO

-- 2.3a Tra cứu khách hàng: tất cả, sắp theo điểm tích lũy giảm dần
EXEC dbo.sp_TraCuuKhachHang NULL, NULL, NULL, NULL, 'DiemTichLuy', 'DESC';
-- 2.3b Tìm "Khôi" trong nhóm hội viên
EXEC dbo.sp_TraCuuKhachHang N'Khôi', NULL, N'HoiVien', NULL, 'Ten', 'ASC';
-- 2.3c Lọc khách vãng lai là nữ, sắp theo tên
EXEC dbo.sp_TraCuuKhachHang NULL, N'Nữ', N'VangLai', NULL, 'Ten', 'ASC';
GO

-- 2.3d Thống kê doanh thu: cả tháng 10/2025; chỉ từ 20/10 đến 23/10 (WHERE); chỉ các ngày đạt từ 400.000 đồng (HAVING)
EXEC dbo.sp_ThongKeDoanhThu '2025-10-01', '2025-10-31', 0;
EXEC dbo.sp_ThongKeDoanhThu '2025-10-20', '2025-10-23', 0;
EXEC dbo.sp_ThongKeDoanhThu '2025-10-01', '2025-10-31', 400000;
GO

-- 2.3e Thống kê với khoảng ngày ngược (mong đợi 50571)
BEGIN TRY
    EXEC dbo.sp_ThongKeDoanhThu '2025-10-31', '2025-10-01', 0;
    PRINT N'  KHÔNG ĐẠT  2.3e tham số sai không bị chặn';
END TRY
BEGIN CATCH EXEC #Loi N'2.3e thống kê với từ ngày sau đến ngày', 50571; END CATCH;
GO

-- 2.3f Thống kê với doanh thu tối thiểu âm (mong đợi 50572)
BEGIN TRY
    EXEC dbo.sp_ThongKeDoanhThu '2025-10-01', '2025-10-31', -1;
    PRINT N'  KHÔNG ĐẠT  2.3f tham số sai không bị chặn';
END TRY
BEGIN CATCH EXEC #Loi N'2.3f thống kê với doanh thu tối thiểu âm', 50572; END CATCH;
GO


-- ############################################################################
-- MỤC 2.4. HÀM (có IF, vòng lặp, con trỏ, truy vấn dữ liệu, kiểm tra tham số; tham số sai trả mã âm)
--   fn_DuBaoSoNgayTonKho (Dũng): số ngày còn bán được = tồn / lượng bán trung bình mỗi ngày trong kỳ xét.
--   fn_DemBanTrong (Thành): số bàn còn trống của một loại bàn trong khoảng giờ [bắt đầu, kết thúc).
-- ############################################################################
PRINT N'';
PRINT N'===== MỤC 2.4. Hàm =====';
GO

-- 2.4a Dự báo số ngày tồn kho của mọi mặt hàng (kỳ xét 7 ngày; số âm là mã lỗi)
SELECT mh.MaMatHang, mh.TenMatHang, mh.SoLuongTon,
       dbo.fn_DuBaoSoNgayTonKho(mh.MaMatHang, 7, NULL) AS SoNgayDuBao
FROM dbo.MAT_HANG AS mh
ORDER BY mh.MaMatHang;

-- 2.4b Các ca của fn_DuBaoSoNgayTonKho
DECLARE @KetQua NVARCHAR(4000);
SELECT @KetQua = STRING_AGG(CONCAT(CASE WHEN v.ThucTe = v.MongDoi THEN N'  ĐẠT        ' ELSE N'  KHÔNG ĐẠT  ' END,
                                   v.Ca, N'  ->  ', v.ThucTe), NCHAR(13) + NCHAR(10)) WITHIN GROUP (ORDER BY v.STT)
FROM (SELECT x.STT, x.Ca, x.MongDoi, dbo.fn_DuBaoSoNgayTonKho(x.MaMatHang, x.SoNgay, NULL) AS ThucTe
      FROM (VALUES (1, N'2.4b thuê gậy (tồn 8, bán 2 trong 7 ngày) = 28.0',   13,   7, CAST(28.0 AS DECIMAL(18,1))),
                   (2, N'2.4b bia Tiger (tồn 132, bán 12 trong 7 ngày) = 77.0', 7,   7, CAST(77.0 AS DECIMAL(18,1))),
                   (3, N'2.4b mặt hàng không tồn tại = -1',                  9999,   7, CAST(-1.0 AS DECIMAL(18,1))),
                   (4, N'2.4b số ngày xét bằng 0 = -2',                         1,   0, CAST(-2.0 AS DECIMAL(18,1))),
                   (5, N'2.4b mặt hàng đã ngừng bán = -3',                      9,   7, CAST(-3.0 AS DECIMAL(18,1))),
                   (6, N'2.4b không có lịch sử bán trong kỳ = -4',              4,   7, CAST(-4.0 AS DECIMAL(18,1)))
           ) AS x (STT, Ca, MaMatHang, SoNgay, MongDoi)) AS v;
PRINT @KetQua;
GO

-- 2.4c Số bàn trống của từng loại bàn trong hai khung giờ ngày 25/10/2025
SELECT lb.MaLoaiBan, lb.TenLoai,
       dbo.fn_DemBanTrong(lb.MaLoaiBan, '2025-10-25 12:00:00', '2025-10-25 14:00:00') AS Trong_12h_14h,
       dbo.fn_DemBanTrong(lb.MaLoaiBan, '2025-10-25 18:00:00', '2025-10-25 20:00:00') AS Trong_18h_20h
FROM dbo.LOAI_BAN AS lb
ORDER BY lb.MaLoaiBan;

-- 2.4d Các ca của fn_DemBanTrong
DECLARE @KetQua NVARCHAR(4000);
SELECT @KetQua = STRING_AGG(CONCAT(CASE WHEN v.ThucTe = v.MongDoi THEN N'  ĐẠT        ' ELSE N'  KHÔNG ĐẠT  ' END,
                                   v.Ca, N'  ->  ', v.ThucTe), NCHAR(13) + NCHAR(10)) WITHIN GROUP (ORDER BY v.STT)
FROM (SELECT x.STT, x.Ca, x.MongDoi, dbo.fn_DemBanTrong(x.MaLoaiBan, x.BatDau, x.KetThuc) AS ThucTe
      FROM (VALUES (1, N'2.4d Pool tiêu chuẩn 12:00-14:00 (chỉ trừ bàn bảo trì) = 3', 1, '2025-10-25 12:00:00', '2025-10-25 14:00:00', 3),
                   (2, N'2.4d Pool tiêu chuẩn 18:00-20:00 (trừ bàn đang chơi, đã đặt, bảo trì) = 1', 1, '2025-10-25 18:00:00', '2025-10-25 20:00:00', 1),
                   (3, N'2.4d Pool thi đấu 18:30-21:30 (trừ hai bàn đã đặt) = 1', 2, '2025-10-25 18:30:00', '2025-10-25 21:30:00', 1),
                   (4, N'2.4d Carom Libre 16:00-18:00 (bàn đang chơi, bàn ngưng sử dụng) = 0', 4, '2025-10-25 16:00:00', '2025-10-25 18:00:00', 0),
                   (5, N'2.4d giờ kết thúc trước giờ bắt đầu = -1', 1, '2025-10-25 20:00:00', '2025-10-25 18:00:00', -1),
                   (6, N'2.4d loại bàn không tồn tại = -2', 999, '2025-10-25 18:00:00', '2025-10-25 20:00:00', -2)
           ) AS x (STT, Ca, MaLoaiBan, BatDau, KetThuc, MongDoi)) AS v;
PRINT @KetQua;
GO

PRINT N'';
PRINT N'Xong kịch bản. Dòng nào KHÔNG ĐẠT là kết quả chưa đúng với mong đợi của ca đó.';
GO
