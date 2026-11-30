-- ============================================================================
-- sql/98_kiem_thu.sql: toàn bộ ca kiểm thử của nhóm (khoảng 160 ca), để tự kiểm tra trước buổi báo cáo.
-- Kịch bản trình bày trên lớp (28 ca theo mục 2.1-2.4) nằm ở 99_demo.sql.
--
-- Cách dùng: dựng CSDL bằng chay_tat_ca.sql rồi chạy cả file. Mỗi ca thay đổi dữ liệu nằm trong một giao tác
-- rồi ROLLBACK, nên chạy bao nhiêu lần dữ liệu mẫu cũng không đổi. Khi cần, bôi đen một phần rồi F5.
-- Kết quả: phần 1 và phần 6 in ĐẠT / KHÔNG ĐẠT ở tab Messages; phần 2-5 có bảng tổng hợp ĐẠT / CẦN KIỂM TRA
-- ở tab Results (cuối mỗi phần).
--
--   Phần 1. RB1-RB3, trigger 1 (mục 2.2.1)                              Trần Duy Nhân
--   Phần 2. RB4-RB6, fn_DemBanTrong (mục 2.4)                           Hoàng Phạm Tiến Thành
--   Phần 3. RB7-RB10, fn_DuBaoSoNgayTonKho (mục 2.4)                    Nguyễn Tiến Dũng
--   Phần 4. RB11-RB14, trigger 2 (mục 2.2.2), sp_ThongKeDoanhThu (2.3)  Phạm Phúc Khang
--   Phần 5. RB15, thủ tục mục 2.1, sp_TraCuuKhachHang (2.3), hàm thêm  Đào Huy Phong
--   Phần 6. Kiểm tra liên phần sau khi gộp (T0-T12)                     Trần Duy Nhân
-- ============================================================================
USE BidaHub;
GO
SET NOCOUNT ON;
GO

-- ############################################################################
-- PHẦN 1. RB1-RB3 VÀ TRIGGER 1 · Người viết: Trần Duy Nhân
--   A. Dữ liệu mẫu thỏa RB1-RB3 (dữ liệu nạp trước khi có trigger nên phải tự kiểm tra)
--   B. Trigger 1 (RB1): các thao tác DML vi phạm bị chặn, mỗi ca một mã lỗi
--   C. Trigger 1 (RB1): các thao tác hợp lệ vẫn đi được (trigger không chặn nhầm)
--   D. RB2, RB3: một ca cho mỗi mã lỗi còn lại
-- Dữ liệu mẫu dùng trong các ca:
--   TK 1 quanly.minh  - NV 1, Quản lý, vai trò Quản lý + Thu ngân, đỉnh cây giám sát
--   TK 2 quanly.huong - NV 2, Quản lý, vai trò Quản lý, do NV 1 giám sát, giám sát NV 4, 5, 7, 8, 9, 11
--   TK 3 thungan.lan  - NV 3, Thu ngân, vai trò Thu ngân
--   TK 8 phucvu.vy    - NV 8, đã nghỉ, tài khoản bị khóa
--   TK 9 phucvu.tuan  - NV 9, Phục vụ, vai trò Phục vụ
--   TK 12 tranbinh92  - hội viên MaKH 1, vai trò Hội viên;  TK 16 hoangyen.hv - hội viên MaKH 5
-- ############################################################################

PRINT N'';
PRINT N'############ PHẦN 1. RB1-RB3 VÀ TRIGGER 1 · Người viết: Trần Duy Nhân ############';
GO

SET NOCOUNT ON;
GO

-- In kết quả của một ca mong đợi bị chặn; gọi trong khối CATCH (ERROR_NUMBER() vẫn đọc được trong thủ tục được gọi).
-- Thủ tục tạm (#) tự mất khi đóng kết nối, không để lại gì trong CSDL.
CREATE OR ALTER PROCEDURE #KetQua @Ca NVARCHAR(200), @MaMongDoi INT
AS
BEGIN
    PRINT CONCAT(CASE WHEN ERROR_NUMBER() = @MaMongDoi THEN N'  ĐẠT        ' ELSE N'  KHÔNG ĐẠT  ' END,
                 @Ca, N'  ->  lỗi ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END
GO

-- ############################################################################
-- PHẦN A. DỮ LIỆU MẪU THỎA RB1-RB3
-- ############################################################################
PRINT N'===== PHẦN A. Dữ liệu mẫu thỏa RB1-RB3 =====';

-- A1 (RB1). Không tài khoản nào thuộc cả nhân viên lẫn hội viên; liệt kê tài khoản chưa có chủ (nếu có).
DECLARE @CaHai INT = (SELECT COUNT(*) FROM dbo.TAI_KHOAN tk
                      WHERE EXISTS (SELECT 1 FROM dbo.NHAN_VIEN nv WHERE nv.MaTK = tk.MaTK)
                        AND EXISTS (SELECT 1 FROM dbo.HOI_VIEN hv WHERE hv.MaTK = tk.MaTK));
DECLARE @MoCoi INT = (SELECT COUNT(*) FROM dbo.TAI_KHOAN tk
                      WHERE NOT EXISTS (SELECT 1 FROM dbo.NHAN_VIEN nv WHERE nv.MaTK = tk.MaTK)
                        AND NOT EXISTS (SELECT 1 FROM dbo.HOI_VIEN hv WHERE hv.MaTK = tk.MaTK));
PRINT CONCAT(CASE WHEN @CaHai = 0 AND @MoCoi = 0 THEN N'  ĐẠT        ' ELSE N'  KHÔNG ĐẠT  ' END,
             N'A1 mỗi tài khoản thuộc đúng một chủ: ', @CaHai, N' tài khoản thuộc cả hai, ', @MoCoi, N' tài khoản chưa có chủ');

SELECT tk.MaTK, tk.TenDangNhap, tk.TrangThai,
       CASE WHEN nv.MaNV IS NOT NULL THEN CONCAT(N'Nhân viên ', nv.MaNV, N' (', nv.ChucVu, N')')
            WHEN hv.MaKH IS NOT NULL THEN CONCAT(N'Hội viên ', hv.MaKH) ELSE N'(chưa có chủ)' END AS ChuTaiKhoan,
       (SELECT STRING_AGG(vt.TenVaiTro, N', ') FROM dbo.DUOC_CAP dc JOIN dbo.VAI_TRO vt ON vt.MaVaiTro = dc.MaVaiTro
        WHERE dc.MaTK = tk.MaTK) AS VaiTro
FROM dbo.TAI_KHOAN tk
LEFT JOIN dbo.NHAN_VIEN nv ON nv.MaTK = tk.MaTK
LEFT JOIN dbo.HOI_VIEN hv  ON hv.MaTK = tk.MaTK
ORDER BY tk.MaTK;

-- A2 (RB1). Vai trò được cấp đúng loại chủ: danh sách vi phạm v_VaiTroSaiChu phải rỗng.
DECLARE @SaiVaiTro INT = (SELECT COUNT(*) FROM dbo.v_VaiTroSaiChu);
PRINT CONCAT(CASE WHEN @SaiVaiTro = 0 THEN N'  ĐẠT        ' ELSE N'  KHÔNG ĐẠT  ' END,
             N'A2 vai trò cấp đúng loại chủ: ', @SaiVaiTro, N' cặp (tài khoản, vai trò) sai');

-- A3 (RB2). Còn ít nhất một tài khoản quản lý đang hoạt động.
DECLARE @SoQuanLy INT = (SELECT COUNT(*) FROM dbo.v_QuanLyHoatDong);
PRINT CONCAT(CASE WHEN @SoQuanLy >= 1 THEN N'  ĐẠT        ' ELSE N'  KHÔNG ĐẠT  ' END,
             N'A3 số quản lý đang hoạt động: ', @SoQuanLy);

-- A4 (RB3). Người giám sát là Quản lý, không ai tự giám sát, không có vòng giám sát, ai cũng đủ 18 tuổi lúc vào làm.
DECLARE @SaiGiamSat INT = (SELECT COUNT(*) FROM dbo.NHAN_VIEN nv JOIN dbo.NHAN_VIEN gs ON gs.MaNV = nv.MaNVGiamSat
                           WHERE gs.ChucVu <> N'Quản lý' OR gs.MaNV = nv.MaNV);
DECLARE @ChuaDu18 INT = (SELECT COUNT(*) FROM dbo.NHAN_VIEN WHERE DATEADD(YEAR, 18, NgaySinh) > NgayVaoLam);
DECLARE @SoNV INT = (SELECT COUNT(*) FROM dbo.NHAN_VIEN), @CoVong INT;
WITH Chuoi AS (
    SELECT MaNV AS Goc, MaNVGiamSat AS Cur, 1 AS Buoc FROM dbo.NHAN_VIEN WHERE MaNVGiamSat IS NOT NULL
    UNION ALL
    SELECT c.Goc, nv.MaNVGiamSat, c.Buoc + 1
    FROM Chuoi c JOIN dbo.NHAN_VIEN nv ON nv.MaNV = c.Cur
    WHERE nv.MaNVGiamSat IS NOT NULL AND c.Cur <> c.Goc AND c.Buoc < @SoNV
)
SELECT @CoVong = COUNT(*) FROM Chuoi WHERE Cur = Goc OR Buoc >= @SoNV OPTION (MAXRECURSION 0);
PRINT CONCAT(CASE WHEN @SaiGiamSat = 0 AND @ChuaDu18 = 0 AND @CoVong = 0 THEN N'  ĐẠT        ' ELSE N'  KHÔNG ĐẠT  ' END,
             N'A4 giám sát và tuổi: ', @SaiGiamSat, N' người giám sát sai, ', @CoVong, N' vòng lặp, ', @ChuaDu18, N' nhân viên chưa đủ 18 tuổi');
GO

-- ############################################################################
-- PHẦN B. TRIGGER 1 (RB1): THAO TÁC VI PHẠM BỊ CHẶN
--
-- Ràng buộc RB1: mỗi tài khoản thuộc đúng một nhân viên hoặc đúng một hội viên, không thuộc đồng thời cả hai;
--   vai trò "Quản lý" chỉ cấp cho tài khoản của nhân viên có chức vụ Quản lý, vai trò "Hội viên" chỉ cấp cho
--   tài khoản của hội viên, các vai trò còn lại chỉ cấp cho tài khoản của nhân viên.
-- Thao tác DML có thể vi phạm và trigger bắt (tên trigger theo sql/03_trigger.sql):
--   DUOC_CAP  INSERT, UPDATE(MaTK, MaVaiTro)          trg_DUOC_CAP_RB1_KiemTraVaiTro   50101, 50102, 50103   (B1-B4, B12)
--   NHAN_VIEN INSERT, UPDATE(MaTK, ChucVu), DELETE    trg_NHAN_VIEN_RB1_TaiKhoan       50104, 50105, 50112   (B5, B6, B9)
--   HOI_VIEN  INSERT, UPDATE(MaTK), DELETE            trg_HOI_VIEN_RB1_TaiKhoan        50106, 50112          (B7, B8, B10, B11)
--   VAI_TRO   UPDATE(TenVaiTro)                       trg_VAI_TRO_RB1_KhongDoiTen      50113                 (B13)
-- ############################################################################
PRINT N'';
PRINT N'===== PHẦN B. Trigger 1 (RB1): thao tác vi phạm bị chặn =====';
GO

-- B1. INSERT DUOC_CAP: cấp vai trò Quản lý cho tài khoản thu ngân thungan.lan (NV 3)
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.DUOC_CAP (MaTK, MaVaiTro) SELECT 3, MaVaiTro FROM dbo.VAI_TRO WHERE TenVaiTro = N'Quản lý';
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  B1 lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #KetQua N'B1 cấp vai trò Quản lý cho tài khoản thu ngân', 50101; END CATCH;
GO

-- B2. INSERT DUOC_CAP: cấp vai trò Hội viên cho tài khoản nhân viên thungan.lan
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.DUOC_CAP (MaTK, MaVaiTro) SELECT 3, MaVaiTro FROM dbo.VAI_TRO WHERE TenVaiTro = N'Hội viên';
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  B2 lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #KetQua N'B2 cấp vai trò Hội viên cho tài khoản nhân viên', 50102; END CATCH;
GO

-- B3. INSERT DUOC_CAP: cấp vai trò Thu ngân cho tài khoản hội viên tranbinh92 (MaKH 1)
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.DUOC_CAP (MaTK, MaVaiTro) SELECT 12, MaVaiTro FROM dbo.VAI_TRO WHERE TenVaiTro = N'Thu ngân';
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  B3 lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #KetQua N'B3 cấp vai trò Thu ngân cho tài khoản hội viên', 50103; END CATCH;
GO

-- B4. UPDATE DUOC_CAP: đổi vai trò Thu ngân của thungan.lan thành Quản lý (đường UPDATE, không phải INSERT)
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dc SET dc.MaVaiTro = (SELECT MaVaiTro FROM dbo.VAI_TRO WHERE TenVaiTro = N'Quản lý')
    FROM dbo.DUOC_CAP dc JOIN dbo.VAI_TRO vt ON vt.MaVaiTro = dc.MaVaiTro
    WHERE dc.MaTK = 3 AND vt.TenVaiTro = N'Thu ngân';
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  B4 lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #KetQua N'B4 đổi vai trò Thu ngân thành Quản lý bằng UPDATE', 50101; END CATCH;
GO

-- B5. UPDATE NHAN_VIEN: gán tài khoản của hội viên (tranbinh92) cho nhân viên NV 5
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.NHAN_VIEN SET MaTK = 12 WHERE MaNV = 5;
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  B5 lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #KetQua N'B5 gán tài khoản hội viên cho nhân viên', 50104; END CATCH;
GO

-- B6. UPDATE NHAN_VIEN: hạ NV 2 xuống Thu ngân khi tài khoản vẫn còn vai trò Quản lý
--     (chuyển trước cấp dưới của NV 2 sang NV 1 để ca này chỉ vi phạm RB1, không vi phạm RB3)
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.NHAN_VIEN SET MaNVGiamSat = 1 WHERE MaNVGiamSat = 2;
    UPDATE dbo.NHAN_VIEN SET ChucVu = N'Thu ngân' WHERE MaNV = 2;
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  B6 lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #KetQua N'B6 hạ chức vụ quản lý khi tài khoản còn vai trò Quản lý', 50105; END CATCH;
GO

-- B7. UPDATE HOI_VIEN: gán tài khoản của nhân viên (thungan.lan) cho hội viên MaKH 1
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.HOI_VIEN SET MaTK = 3 WHERE MaKH = 1;
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  B7 lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #KetQua N'B7 gán tài khoản nhân viên cho hội viên', 50106; END CATCH;
GO

-- B8. UPDATE HOI_VIEN: gỡ tài khoản tranbinh92 khỏi hội viên MaKH 1 khi tài khoản còn vai trò Hội viên
--     (nếu lọt, tài khoản 12 mang vai trò Hội viên mà không thuộc hội viên nào, rồi có thể gán cho nhân viên)
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.HOI_VIEN SET MaTK = NULL WHERE MaKH = 1;
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  B8 lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #KetQua N'B8 gỡ tài khoản khỏi hội viên khi còn vai trò Hội viên', 50112; END CATCH;
GO

-- B9. UPDATE NHAN_VIEN: đổi NV 9 sang tài khoản mới, tài khoản cũ phucvu.tuan bị bỏ lại vẫn còn vai trò Phục vụ
--     (trigger phải nhìn bảng deleted mới thấy tài khoản cũ)
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.TAI_KHOAN (TenDangNhap, MatKhau, Email)
    VALUES (N'phucvu.tuan2', REPLICATE('a', 64), N'phucvu.tuan2@bidahub.vn');
    UPDATE dbo.NHAN_VIEN SET MaTK = SCOPE_IDENTITY() WHERE MaNV = 9;
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  B9 lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #KetQua N'B9 đổi tài khoản nhân viên, tài khoản cũ còn vai trò', 50112; END CATCH;
GO

-- B10. DELETE HOI_VIEN: xóa hội viên MaKH 5 khi tài khoản hoangyen.hv còn vai trò Hội viên
BEGIN TRY
    BEGIN TRANSACTION;
    DELETE FROM dbo.HOI_VIEN WHERE MaKH = 5;
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  B10 lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #KetQua N'B10 xóa hội viên khi tài khoản còn vai trò Hội viên', 50112; END CATCH;
GO

-- B11. DELETE KHACH_HANG: xóa khách hàng thì HOI_VIEN bị xóa dây chuyền (ON DELETE CASCADE), trigger trên HOI_VIEN vẫn chạy
--      (tạo khách thử mới để không vướng phiên chơi, phiếu đặt bàn của khách có sẵn)
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @MaKH INT, @MaTK INT;
    INSERT INTO dbo.KHACH_HANG (Ho, Ten) VALUES (N'Thử', N'Dây Chuyền');
    SET @MaKH = SCOPE_IDENTITY();
    INSERT INTO dbo.TAI_KHOAN (TenDangNhap, MatKhau, Email) VALUES (N'thu.daychuyen', REPLICATE('b', 64), N'thu.daychuyen@bidahub.vn');
    SET @MaTK = SCOPE_IDENTITY();
    INSERT INTO dbo.HOI_VIEN (MaKH, MaHang, MaTK) VALUES (@MaKH, 1, @MaTK);
    INSERT INTO dbo.DUOC_CAP (MaTK, MaVaiTro) SELECT @MaTK, MaVaiTro FROM dbo.VAI_TRO WHERE TenVaiTro = N'Hội viên';
    DELETE FROM dbo.KHACH_HANG WHERE MaKH = @MaKH;
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  B11 lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #KetQua N'B11 xóa khách hàng, hội viên bị xóa dây chuyền khi còn vai trò', 50112; END CATCH;
GO

-- B12. Một lệnh INSERT nhiều dòng: (thungan.lan, Phục vụ) hợp lệ và (thungan.lan, Quản lý) sai.
--      Trigger chạy một lần cho cả lệnh: cả lệnh bị hủy, dòng hợp lệ cũng không được ghi.
DECLARE @CoPhucVu INT;
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.DUOC_CAP (MaTK, MaVaiTro)
    SELECT 3, MaVaiTro FROM dbo.VAI_TRO WHERE TenVaiTro IN (N'Phục vụ', N'Quản lý');
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  B12 lệnh sai không bị chặn';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    EXEC #KetQua N'B12 lệnh nhiều dòng có một dòng sai', 50101;
    SELECT @CoPhucVu = COUNT(*) FROM dbo.DUOC_CAP dc JOIN dbo.VAI_TRO vt ON vt.MaVaiTro = dc.MaVaiTro
    WHERE dc.MaTK = 3 AND vt.TenVaiTro = N'Phục vụ';
    PRINT CONCAT(N'             sau lệnh: thungan.lan có vai trò Phục vụ? ', CASE WHEN @CoPhucVu = 0 THEN N'không (cả lệnh đã bị hủy)' ELSE N'CÓ (sai)' END);
END CATCH;
GO

-- B13. UPDATE VAI_TRO: đổi tên vai trò Quản lý (đổi nghĩa vai trò của mọi tài khoản đã được cấp)
BEGIN TRY
    BEGIN TRANSACTION;
    DELETE dc FROM dbo.DUOC_CAP dc JOIN dbo.VAI_TRO vt ON vt.MaVaiTro = dc.MaVaiTro WHERE vt.TenVaiTro = N'Pha chế';
    DELETE FROM dbo.VAI_TRO WHERE TenVaiTro = N'Pha chế';       -- nhường tên "Pha chế" để không vướng UNIQUE
    UPDATE dbo.VAI_TRO SET TenVaiTro = N'Pha chế' WHERE TenVaiTro = N'Quản lý';
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  B13 lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #KetQua N'B13 đổi tên vai trò Quản lý', 50113; END CATCH;
GO

-- ############################################################################
-- PHẦN C. TRIGGER 1 (RB1): THAO TÁC HỢP LỆ VẪN ĐI ĐƯỢC
-- ############################################################################
PRINT N'';
PRINT N'===== PHẦN C. Trigger 1 (RB1): thao tác hợp lệ vẫn đi được =====';
GO

-- C1. Thêm nhân viên mới đúng thứ tự: tài khoản -> nhân viên -> vai trò đúng chức vụ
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

    SELECT N'C1' AS Ca, nv.MaNV, nv.Ho + N' ' + ISNULL(nv.TenDem + N' ', N'') + nv.Ten AS HoTen, nv.ChucVu,
           tk.TenDangNhap, vt.TenVaiTro
    FROM dbo.NHAN_VIEN nv JOIN dbo.TAI_KHOAN tk ON tk.MaTK = nv.MaTK
    JOIN dbo.DUOC_CAP dc ON dc.MaTK = tk.MaTK JOIN dbo.VAI_TRO vt ON vt.MaVaiTro = dc.MaVaiTro
    WHERE nv.MaNV = @MaNV;
    ROLLBACK TRANSACTION;
    PRINT N'  ĐẠT        C1 thêm nhân viên mới kèm tài khoản và vai trò Thu ngân';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT  C1 bị chặn nhầm  ->  lỗi ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
GO

-- C2. Hạ NV 2 xuống Thu ngân đúng quy trình; mỗi lệnh đều để CSDL ở trạng thái hợp lệ
--     (trigger kiểm tra sau từng lệnh, SQL Server không có ràng buộc hoãn tới cuối giao tác nên thứ tự quan trọng)
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.NHAN_VIEN SET MaNVGiamSat = 1 WHERE MaNVGiamSat = 2;                      -- 1. chuyển cấp dưới sang NV 1
    DELETE dc FROM dbo.DUOC_CAP dc JOIN dbo.VAI_TRO vt ON vt.MaVaiTro = dc.MaVaiTro
    WHERE dc.MaTK = 2 AND vt.TenVaiTro = N'Quản lý';                                   -- 2. gỡ vai trò Quản lý
    UPDATE dbo.NHAN_VIEN SET ChucVu = N'Thu ngân' WHERE MaNV = 2;                       -- 3. đổi chức vụ
    INSERT INTO dbo.DUOC_CAP (MaTK, MaVaiTro) SELECT 2, MaVaiTro FROM dbo.VAI_TRO WHERE TenVaiTro = N'Thu ngân';  -- 4. cấp vai trò mới

    SELECT N'C2' AS Ca, nv.MaNV, nv.ChucVu, tk.TenDangNhap,
           (SELECT STRING_AGG(vt.TenVaiTro, N', ') FROM dbo.DUOC_CAP dc JOIN dbo.VAI_TRO vt ON vt.MaVaiTro = dc.MaVaiTro
            WHERE dc.MaTK = tk.MaTK) AS VaiTro,
           (SELECT COUNT(*) FROM dbo.v_QuanLyHoatDong) AS SoQuanLyConLai
    FROM dbo.NHAN_VIEN nv JOIN dbo.TAI_KHOAN tk ON tk.MaTK = nv.MaTK WHERE nv.MaNV = 2;
    ROLLBACK TRANSACTION;
    PRINT N'  ĐẠT        C2 hạ chức vụ quản lý theo đúng 4 bước';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT  C2 bị chặn nhầm  ->  lỗi ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
GO

-- C3. Gỡ vai trò Hội viên của hoangyen.hv trước rồi mới xóa hội viên MaKH 5 (quy trình đúng của B10)
BEGIN TRY
    BEGIN TRANSACTION;
    DELETE FROM dbo.DUOC_CAP WHERE MaTK = 16;
    DELETE FROM dbo.HOI_VIEN WHERE MaKH = 5;
    ROLLBACK TRANSACTION;
    PRINT N'  ĐẠT        C3 gỡ vai trò rồi xóa hội viên';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT  C3 bị chặn nhầm  ->  lỗi ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
GO

-- C4. Sửa cột không liên quan RB1 (số điện thoại nhân viên, điểm hội viên): trigger thoát sớm nhờ UPDATE(cột)
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.NHAN_VIEN SET SoDienThoai = '0900000000' WHERE MaNV = 3;
    UPDATE dbo.HOI_VIEN SET DiemTichLuy = DiemTichLuy + 1 WHERE MaKH = 1;
    ROLLBACK TRANSACTION;
    PRINT N'  ĐẠT        C4 sửa cột không liên quan RB1';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT  C4 bị chặn nhầm  ->  lỗi ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
GO

-- ############################################################################
-- PHẦN D. RB2, RB3: MỘT CA CHO MỖI MÃ LỖI CÒN LẠI CỦA NHÂN
-- ############################################################################
PRINT N'';
PRINT N'===== PHẦN D. RB2, RB3 =====';
GO

-- D1 (RB2). Khóa cả hai tài khoản quản lý: hệ thống phải còn ít nhất một quản lý đang hoạt động
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.TAI_KHOAN SET TrangThai = N'Bị khóa' WHERE MaTK IN (1, 2);
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  D1 lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #KetQua N'D1 khóa quản lý cuối cùng', 50107; END CATCH;
GO

-- D2 (RB2). Nhân viên đã nghỉ (NV 8, tài khoản bị khóa) mở phiên chơi.
--     Trigger trg_PHIEN_CHOI_RB2_NhanVienMoPhien (50111) nằm trong sql/03_trigger.sql;
--     nếu CSDL chưa nạp file đó thì ca này tự bỏ qua.
IF OBJECT_ID(N'dbo.trg_PHIEN_CHOI_RB2_NhanVienMoPhien', N'TR') IS NULL
    PRINT N'  (bỏ qua)   D2 cần chạy sql/03_trigger.sql trước';
ELSE
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO dbo.PHIEN_CHOI (GioBatDau, MaNVMoPhien) VALUES ('2025-10-25 16:00', 8);
        ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  D2 lệnh sai không bị chặn';
    END TRY
    BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #KetQua N'D2 nhân viên đã nghỉ mở phiên chơi', 50111; END CATCH;
END
GO

-- D3 (RB3). Người giám sát của NV 5 là thu ngân NV 3
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.NHAN_VIEN SET MaNVGiamSat = 3 WHERE MaNV = 5;
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  D3 lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #KetQua N'D3 người giám sát không phải Quản lý', 50108; END CATCH;
GO

-- D4 (RB3). Hạ NV 2 xuống Thu ngân khi NV 2 vẫn đang giám sát người khác
--     (gỡ vai trò Quản lý trước để ca này chỉ vi phạm RB3, không vi phạm RB1)
BEGIN TRY
    BEGIN TRANSACTION;
    DELETE dc FROM dbo.DUOC_CAP dc JOIN dbo.VAI_TRO vt ON vt.MaVaiTro = dc.MaVaiTro
    WHERE dc.MaTK = 2 AND vt.TenVaiTro = N'Quản lý';
    UPDATE dbo.NHAN_VIEN SET ChucVu = N'Thu ngân' WHERE MaNV = 2;
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  D4 lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #KetQua N'D4 hạ chức người đang giám sát người khác', 50109; END CATCH;
GO

-- D5 (RB3). Vòng giám sát 1 -> 2 -> 1: cho NV 1 do NV 2 giám sát (NV 2 đang do NV 1 giám sát)
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.NHAN_VIEN SET MaNVGiamSat = 2 WHERE MaNV = 1;
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  D5 lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #KetQua N'D5 vòng giám sát 1 -> 2 -> 1', 50110; END CATCH;
GO

PRINT N'';
PRINT N'Xong sql/98_kiem_thu.sql. Mọi ca đã ROLLBACK, dữ liệu mẫu không đổi.';
GO


-- ############################################################################
-- PHẦN 2. RB4-RB6 VÀ fn_DemBanTrong · Người viết: Hoàng Phạm Tiến Thành
-- Bảng tổng hợp #KetQuaThanh ở cuối phần, kèm bảng gọi thử fn_DemBanTrong trên 5 loại bàn.
-- ############################################################################

PRINT N'';
PRINT N'############ PHẦN 2. RB4-RB6 VÀ fn_DemBanTrong · Người viết: Hoàng Phạm Tiến Thành ############';
GO

SET NOCOUNT ON;
GO

IF OBJECT_ID(N'tempdb..#KetQuaThanh') IS NOT NULL DROP TABLE #KetQuaThanh;
CREATE TABLE #KetQuaThanh
(
    STT      INT IDENTITY(1,1) PRIMARY KEY,
    CaThu    NVARCHAR(150),
    MaLoi    INT NULL,
    ThongBao NVARCHAR(4000) NULL,
    KetQua   NVARCHAR(20)
);
GO

-- ============================================================================
-- PHẦN 1: KIỂM THỬ CHECK & RB4 TRÊN KHUNG_GIA
-- ============================================================================
PRINT N'===== PHẦN 1: RB4 - KHUNG GIÁ KHÔNG CHỒNG LẤN =====';
GO

-- 1.1. CHECK CK_KhungGia_Gio: GioKetThuc <= GioBatDau. Mong đợi: lỗi 547
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.KHUNG_GIA (MaLoaiBan, SoThuTuKhung, TenKhung, LoaiNgayApDung, GioBatDau, GioKetThuc, DonGiaMoiGio)
    VALUES (1, 99, N'Khung lỗi giờ', N'Ngày thường', '15:00:00', '14:00:00', 60000);
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.1. CK_KhungGia_Gio: GioKetThuc <= GioBatDau (547)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma11 INT = ERROR_NUMBER(), @Loi11 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.1. CK_KhungGia_Gio: GioKetThuc <= GioBatDau (547)', @Ma11, @Loi11,
            CASE WHEN @Ma11 = 547 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 1.2. CHECK CK_KhungGia_DonGia: DonGiaMoiGio <= 0. Mong đợi: lỗi 547
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.KHUNG_GIA (MaLoaiBan, SoThuTuKhung, TenKhung, LoaiNgayApDung, GioBatDau, GioKetThuc, DonGiaMoiGio)
    VALUES (1, 99, N'Khung lỗi giá', N'Ngày thường', '06:00:00', '08:00:00', 0);
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.2. CK_KhungGia_DonGia: DonGiaMoiGio <= 0 (547)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma12 INT = ERROR_NUMBER(), @Loi12 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.2. CK_KhungGia_DonGia: DonGiaMoiGio <= 0 (547)', @Ma12, @Loi12,
            CASE WHEN @Ma12 = 547 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 1.3. RB4 (INSERT): Thêm khung giá chồng lấn giờ với khung 1 & 2 cùng loại bàn 1, Ngày thường. Mong đợi: lỗi 50301
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.KHUNG_GIA (MaLoaiBan, SoThuTuKhung, TenKhung, LoaiNgayApDung, GioBatDau, GioKetThuc, DonGiaMoiGio)
    VALUES (1, 7, N'Khung trưa chồng lấn', N'Ngày thường', '11:00:00', '13:30:00', 70000);
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.3. RB4 INSERT khung giá chồng giờ (50301)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma13 INT = ERROR_NUMBER(), @Loi13 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.3. RB4 INSERT khung giá chồng giờ (50301)', @Ma13, @Loi13,
            CASE WHEN @Ma13 = 50301 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 1.4. RB4 (UPDATE): Kéo dài GioKetThuc khung 1 (08:00-12:00) thành 13:00 gây chồng khung 2 (12:00-18:00). Mong đợi: lỗi 50301
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.KHUNG_GIA
    SET GioKetThuc = '13:00:00'
    WHERE MaLoaiBan = 1 AND SoThuTuKhung = 1;
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.4. RB4 UPDATE kéo dài giờ gây chồng lấn (50301)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma14 INT = ERROR_NUMBER(), @Loi14 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.4. RB4 UPDATE kéo dài giờ gây chồng lấn (50301)', @Ma14, @Loi14,
            CASE WHEN @Ma14 = 50301 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 1.5. RB4 hợp lệ: Thêm khung sáng sớm 06:00-08:00 nối tiếp khung 1 (08:00-12:00) rồi ROLLBACK
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.KHUNG_GIA (MaLoaiBan, SoThuTuKhung, TenKhung, LoaiNgayApDung, GioBatDau, GioKetThuc, DonGiaMoiGio)
    VALUES (1, 7, N'Khung sáng sớm', N'Ngày thường', '06:00:00', '08:00:00', 50000);
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.5. RB4 Thêm khung giá nối tiếp hợp lệ (06:00-08:00)', NULL, N'Thêm hợp lệ rồi ROLLBACK', N'ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma15 INT = ERROR_NUMBER(), @Loi15 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.5. RB4 Thêm khung giá nối tiếp hợp lệ', @Ma15, @Loi15, N'CẦN KIỂM TRA');
END CATCH;
GO

-- ============================================================================
-- PHẦN 2: KIỂM THỬ RB5 TRÊN PHIEU_DAT_BAN, GIU_BAN, BAN
-- ============================================================================
PRINT N'===== PHẦN 2: RB5 - PHIẾU ĐẶT BÀN & GIỮ BÀN =====';
GO

-- 2.1. RB5: MaKH = 4 đã có 1 phiếu 'Chờ xác nhận' (MaDatBan = 7); thêm 3 phiếu nữa -> 4 phiếu chờ. Mong đợi: lỗi 50302
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.PHIEU_DAT_BAN
        (GioBatDauDuKien, GioKetThucDuKien, SoNguoi, KenhTiepNhan, TrangThai, MaKH, MaNVTiepNhan)
    VALUES
        ('2025-10-27 10:00:00', '2025-10-27 12:00:00', 2, N'Ứng dụng', N'Chờ xác nhận', 4, NULL),
        ('2025-10-27 14:00:00', '2025-10-27 16:00:00', 2, N'Ứng dụng', N'Chờ xác nhận', 4, NULL),
        ('2025-10-27 18:00:00', '2025-10-27 20:00:00', 2, N'Ứng dụng', N'Chờ xác nhận', 4, NULL);
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.1. RB5 Quá 3 phiếu Chờ xác nhận mỗi khách (50302)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma21 INT = ERROR_NUMBER(), @Loi21 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.1. RB5 Quá 3 phiếu Chờ xác nhận mỗi khách (50302)', @Ma21, @Loi21,
            CASE WHEN @Ma21 = 50302 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 2.2. RB5: Xác nhận phiếu MaDatBan = 7 khi chưa giữ bàn nào trong GIU_BAN. Mong đợi: lỗi 50303
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.PHIEU_DAT_BAN
    SET TrangThai = N'Đã xác nhận', MaNVTiepNhan = 3
    WHERE MaDatBan = 7;
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.2. RB5 Xác nhận phiếu chưa giữ bàn nào (50303)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma22 INT = ERROR_NUMBER(), @Loi22 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.2. RB5 Xác nhận phiếu chưa giữ bàn nào (50303)', @Ma22, @Loi22,
            CASE WHEN @Ma22 = 50303 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 2.3. RB5: Xóa bàn giữ cuối cùng (MaBan = 3) của phiếu Đã xác nhận (MaDatBan = 4). Mong đợi: lỗi 50303
BEGIN TRY
    BEGIN TRANSACTION;
    DELETE FROM dbo.GIU_BAN
    WHERE MaDatBan = 4 AND MaBan = 3;
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.3. RB5 Xóa bàn giữ cuối cùng của phiếu Đã xác nhận (50303)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma23 INT = ERROR_NUMBER(), @Loi23 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.3. RB5 Xóa bàn giữ cuối cùng của phiếu Đã xác nhận (50303)', @Ma23, @Loi23,
            CASE WHEN @Ma23 = 50303 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 2.4. RB5: Gán bàn đang bảo trì (MaBan = 11) cho phiếu đặt bàn (MaDatBan = 7). Mong đợi: lỗi 50304
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.GIU_BAN (MaDatBan, MaBan) VALUES (7, 11);
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.4. RB5 Giữ bàn đang bảo trì (50304)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma24 INT = ERROR_NUMBER(), @Loi24 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.4. RB5 Giữ bàn đang bảo trì (50304)', @Ma24, @Loi24,
            CASE WHEN @Ma24 = 50304 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 2.5. RB5: Chuyển bàn đang được phiếu Đã xác nhận giữ (MaBan = 3) sang 'Đang bảo trì'. Mong đợi: lỗi 50304
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.BAN
    SET TrangThai = N'Đang bảo trì'
    WHERE MaBan = 3;
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.5. RB5 Đổi bàn đang giữ sang bảo trì (50304)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma25 INT = ERROR_NUMBER(), @Loi25 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.5. RB5 Đổi bàn đang giữ sang bảo trì (50304)', @Ma25, @Loi25,
            CASE WHEN @Ma25 = 50304 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 2.6. RB5: Hai phiếu Đã xác nhận giữ cùng MaBan = 3 bị chồng giờ dự kiến
--      (MaDatBan = 4 giữ 25/10 18:00-20:00; phiếu mới giữ 25/10 19:00-21:00). Mong đợi: lỗi 50305
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.PHIEU_DAT_BAN
        (GioBatDauDuKien, GioKetThucDuKien, SoNguoi, KenhTiepNhan, TrangThai, MaKH, MaNVTiepNhan)
    VALUES ('2025-10-25 19:00:00', '2025-10-25 21:00:00', 4, N'Điện thoại', N'Chờ xác nhận', 1, 3);
    DECLARE @MaDatMoi INT = SCOPE_IDENTITY();
    INSERT INTO dbo.GIU_BAN (MaDatBan, MaBan) VALUES (@MaDatMoi, 3);
    UPDATE dbo.PHIEU_DAT_BAN SET TrangThai = N'Đã xác nhận' WHERE MaDatBan = @MaDatMoi;
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.6. RB5 Giữ trùng 1 bàn ở khung giờ chồng lấn (50305)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma26 INT = ERROR_NUMBER(), @Loi26 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.6. RB5 Giữ trùng 1 bàn ở khung giờ chồng lấn (50305)', @Ma26, @Loi26,
            CASE WHEN @Ma26 = 50305 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 2.7. RB5 hợp lệ: Gán bàn S01 (MaBan = 10) cho phiếu MaDatBan = 7 rồi xác nhận -> BAN 10 tự chuyển 'Đã đặt'
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.GIU_BAN (MaDatBan, MaBan) VALUES (7, 10);
    UPDATE dbo.PHIEU_DAT_BAN
    SET TrangThai = N'Đã xác nhận', MaNVTiepNhan = 3
    WHERE MaDatBan = 7;
    DECLARE @TrangThaiBan10 NVARCHAR(30) = (SELECT TrangThai FROM dbo.BAN WHERE MaBan = 10);
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.7. RB5 Xác nhận phiếu hợp lệ (MaDatBan=7 giữ MaBan=10)', NULL,
            N'BAN 10 tự cập nhật trạng thái: ' + @TrangThaiBan10 + N' rồi ROLLBACK',
            CASE WHEN @TrangThaiBan10 = N'Đã đặt' THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END TRY
BEGIN CATCH
    DECLARE @Ma27 INT = ERROR_NUMBER(), @Loi27 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.7. RB5 Xác nhận phiếu hợp lệ (MaDatBan=7)', @Ma27, @Loi27, N'CẦN KIỂM TRA');
END CATCH;
GO

-- ============================================================================
-- PHẦN 3: KIỂM THỬ RB6 TRÊN PHIEN_CHOI, DOAN_SU_DUNG_BAN, GIU_BAN
-- ============================================================================
PRINT N'===== PHẦN 3: RB6 - PHIÊN XUẤT PHÁT TỪ PHIẾU ĐẶT BÀN =====';
GO

-- 3.1. RB6: Mở phiên từ phiếu 'Đã hủy' (MaDatBan = 8, MaKH = 8). Mong đợi: lỗi 50306
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.PHIEN_CHOI (GioBatDau, TrangThai, MaDatBan, MaNVMoPhien, MaKH)
    VALUES ('2025-10-18 15:00:00', N'Đang chơi', 8, 3, 8);
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'3.1. RB6 Mở phiên từ phiếu Đã hủy (50306)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma31 INT = ERROR_NUMBER(), @Loi31 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'3.1. RB6 Mở phiên từ phiếu Đã hủy (50306)', @Ma31, @Loi31,
            CASE WHEN @Ma31 = 50306 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 3.2. RB6: Mở phiên từ phiếu 'Không đến' (MaDatBan = 9, MaKH = 9). Mong đợi: lỗi 50306
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.PHIEN_CHOI (GioBatDau, TrangThai, MaDatBan, MaNVMoPhien, MaKH)
    VALUES ('2025-10-19 19:00:00', N'Đang chơi', 9, 3, 9);
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'3.2. RB6 Mở phiên từ phiếu Không đến (50306)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma32 INT = ERROR_NUMBER(), @Loi32 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'3.2. RB6 Mở phiên từ phiếu Không đến (50306)', @Ma32, @Loi32,
            CASE WHEN @Ma32 = 50306 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 3.3. RB6: Mở phiên từ phiếu 'Đã xác nhận' (MaDatBan = 4, của MaKH = 3) nhưng ghi nhầm MaKH = 1. Mong đợi: lỗi 50307
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.PHIEN_CHOI (GioBatDau, TrangThai, MaDatBan, MaNVMoPhien, MaKH)
    VALUES ('2025-10-25 18:00:00', N'Đang chơi', 4, 3, 1);
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'3.3. RB6 Mở phiên sai khách hàng của phiếu đặt (50307)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma33 INT = ERROR_NUMBER(), @Loi33 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'3.3. RB6 Mở phiên sai khách hàng của phiếu đặt (50307)', @Ma33, @Loi33,
            CASE WHEN @Ma33 = 50307 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 3.4. RB6: Mở phiên đúng khách từ MaDatBan = 4 (giữ bàn 3), nhưng đoạn đầu tiên mở trên bàn 1. Mong đợi: lỗi 50308
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.PHIEN_CHOI (GioBatDau, TrangThai, MaDatBan, MaNVMoPhien, MaKH)
    VALUES ('2025-10-25 18:00:00', N'Đang chơi', 4, 3, 3);
    DECLARE @MaPhienMoi INT = SCOPE_IDENTITY();
    INSERT INTO dbo.DOAN_SU_DUNG_BAN
        (MaPhien, SoThuTuDoan, GioBatDauDung, GioKetThucDung, DonGiaApDung, MaBan, MaLoaiBan, SoThuTuKhung)
    VALUES (@MaPhienMoi, 1, '2025-10-25 18:00:00', NULL, 100000, 1, 1, 5);
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'3.4. RB6 Đoạn đầu tiên dùng bàn không nằm trong GIU_BAN (50308)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma34 INT = ERROR_NUMBER(), @Loi34 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'3.4. RB6 Đoạn đầu tiên dùng bàn không nằm trong GIU_BAN (50308)', @Ma34, @Loi34,
            CASE WHEN @Ma34 = 50308 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 3.4b. RB6 trên PHIEN_CHOI: Phiên đã có đoạn (MaPhien = 10, MaKH = 3, đoạn đầu dùng MaBan = 9)
--       đổi sang phiếu MaDatBan = 4 (cùng MaKH = 3 nhưng giữ MaBan = 3). Mong đợi: lỗi 50308
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.PHIEN_CHOI
    SET MaDatBan = 4
    WHERE MaPhien = 10;
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'3.4b. RB6 Đổi MaDatBan của phiên đã có đoạn lệch bàn giữ (50308)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma34b INT = ERROR_NUMBER(), @Loi34b NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'3.4b. RB6 Đổi MaDatBan của phiên đã có đoạn lệch bàn giữ (50308)', @Ma34b, @Loi34b,
            CASE WHEN @Ma34b = 50308 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 3.5. RB6: Xóa bàn giữ (MaDatBan = 1, MaBan = 1) đang được đoạn đầu tiên của MaPhien = 2 sử dụng. Mong đợi: lỗi 50309
BEGIN TRY
    BEGIN TRANSACTION;
    DELETE FROM dbo.GIU_BAN
    WHERE MaDatBan = 1 AND MaBan = 1;
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'3.5. RB6 Xóa bàn giữ đang được đoạn đầu phiên sử dụng (50309)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma35 INT = ERROR_NUMBER(), @Loi35 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'3.5. RB6 Xóa bàn giữ đang được đoạn đầu phiên sử dụng (50309)', @Ma35, @Loi35,
            CASE WHEN @Ma35 = 50309 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 3.6. RB6 hợp lệ: Mở phiên từ MaDatBan = 4 (MaKH = 3), mở đoạn đầu trên bàn đã giữ (MaBan = 3)
--      -> Phiếu 4 tự động chuyển sang 'Đã chuyển thành phiên', bàn 3 tự chuyển sang 'Đang chơi'
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.PHIEN_CHOI (GioBatDau, TrangThai, MaDatBan, MaNVMoPhien, MaKH)
    VALUES ('2025-10-25 18:00:00', N'Đang chơi', 4, 3, 3);
    DECLARE @MaPhienHopLe INT = SCOPE_IDENTITY();
    INSERT INTO dbo.DOAN_SU_DUNG_BAN
        (MaPhien, SoThuTuDoan, GioBatDauDung, GioKetThucDung, DonGiaApDung, MaBan, MaLoaiBan, SoThuTuKhung)
    VALUES (@MaPhienHopLe, 1, '2025-10-25 18:00:00', NULL, 100000, 3, 1, 5);
    DECLARE @TrangThaiPhieu4 NVARCHAR(30) = (SELECT TrangThai FROM dbo.PHIEU_DAT_BAN WHERE MaDatBan = 4);
    DECLARE @TrangThaiBan3   NVARCHAR(30) = (SELECT TrangThai FROM dbo.BAN WHERE MaBan = 3);
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'3.6. RB6 Mở phiên hợp lệ từ phiếu đặt bàn (MaDatBan=4)', NULL,
            N'Phiếu 4 -> ' + @TrangThaiPhieu4 + N', Bàn 3 -> ' + @TrangThaiBan3 + N' rồi ROLLBACK',
            CASE WHEN @TrangThaiPhieu4 = N'Đã chuyển thành phiên' AND @TrangThaiBan3 = N'Đang chơi'
                 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END TRY
BEGIN CATCH
    DECLARE @Ma36 INT = ERROR_NUMBER(), @Loi36 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'3.6. RB6 Mở phiên hợp lệ từ phiếu đặt bàn (MaDatBan=4)', @Ma36, @Loi36, N'CẦN KIỂM TRA');
END CATCH;
GO

-- ============================================================================
-- PHẦN 4: KIỂM THỬ HÀM fn_DemBanTrong (MỤC 2.4)
-- ============================================================================
PRINT N'===== PHẦN 4: HÀM fn_DemBanTrong (CURSOR) =====';
GO

DECLARE @Kq41 INT = dbo.fn_DemBanTrong(1, '2025-10-25 20:00:00', '2025-10-25 18:00:00');
INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
VALUES (N'4.1. fn_DemBanTrong: giờ kết thúc <= giờ bắt đầu -> -1', NULL,
        N'Kết quả = ' + CAST(@Kq41 AS NVARCHAR(20)),
        CASE WHEN @Kq41 = -1 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);

DECLARE @Kq42 INT = dbo.fn_DemBanTrong(999, '2025-10-25 18:00:00', '2025-10-25 20:00:00');
INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
VALUES (N'4.2. fn_DemBanTrong: loại bàn không tồn tại (999) -> -2', NULL,
        N'Kết quả = ' + CAST(@Kq42 AS NVARCHAR(20)),
        CASE WHEN @Kq42 = -2 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);

DECLARE @Kq43 INT = dbo.fn_DemBanTrong(1, '2025-10-25 12:00:00', '2025-10-25 14:00:00');
INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
VALUES (N'4.3. fn_DemBanTrong: Pool TC (1) lúc 12:00-14:00 (chỉ trừ bàn 11 bảo trì) -> 3', NULL,
        N'Kết quả = ' + CAST(@Kq43 AS NVARCHAR(20)),
        CASE WHEN @Kq43 = 3 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);

DECLARE @Kq44 INT = dbo.fn_DemBanTrong(1, '2025-10-25 18:00:00', '2025-10-25 20:00:00');
INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
VALUES (N'4.4. fn_DemBanTrong: Pool TC (1) lúc 18:00-20:00 (trừ P02 chơi, P03 đặt, P07 bảo trì) -> 1', NULL,
        N'Kết quả = ' + CAST(@Kq44 AS NVARCHAR(20)),
        CASE WHEN @Kq44 = 1 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);

DECLARE @Kq45 INT = dbo.fn_DemBanTrong(2, '2025-10-25 18:30:00', '2025-10-25 21:30:00');
INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
VALUES (N'4.5. fn_DemBanTrong: Pool TĐ (2) lúc 18:30-21:30 (trừ P05, P06 đặt) -> 1', NULL,
        N'Kết quả = ' + CAST(@Kq45 AS NVARCHAR(20)),
        CASE WHEN @Kq45 = 1 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);

DECLARE @Kq46 INT = dbo.fn_DemBanTrong(4, '2025-10-25 16:00:00', '2025-10-25 18:00:00');
INSERT INTO #KetQuaThanh (CaThu, MaLoi, ThongBao, KetQua)
VALUES (N'4.6. fn_DemBanTrong: Carom Libre (4) lúc 16:00-18:00 (L01 chơi, L02 ngưng) -> 0', NULL,
        N'Kết quả = ' + CAST(@Kq46 AS NVARCHAR(20)),
        CASE WHEN @Kq46 = 0 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
GO

-- ============================================================================
-- TỔNG HỢP KẾT QUẢ KIỂM THỬ
-- ============================================================================
PRINT N'===== TỔNG HỢP KẾT QUẢ DEMO THÀNH =====';
SELECT STT, CaThu, MaLoi, KetQua, ThongBao
FROM #KetQuaThanh
ORDER BY STT;

SELECT
    SUM(CASE WHEN KetQua = N'ĐẠT' THEN 1 ELSE 0 END) AS SoCaDat,
    SUM(CASE WHEN KetQua <> N'ĐẠT' THEN 1 ELSE 0 END) AS SoCaCanKiemTra,
    COUNT(*) AS TongSoCa
FROM #KetQuaThanh;

-- Bảng minh họa gọi fn_DemBanTrong trên cả 5 loại bàn ở 2 khung giờ 25/10/2025
SELECT
    lb.MaLoaiBan,
    lb.TenLoai,
    dbo.fn_DemBanTrong(lb.MaLoaiBan, '2025-10-25 12:00:00', '2025-10-25 14:00:00') AS Trong_12h_14h,
    dbo.fn_DemBanTrong(lb.MaLoaiBan, '2025-10-25 18:30:00', '2025-10-25 20:30:00') AS Trong_18h30_20h30
FROM dbo.LOAI_BAN AS lb
ORDER BY lb.MaLoaiBan;
GO


-- ############################################################################
-- PHẦN 3. RB7-RB10 VÀ fn_DuBaoSoNgayTonKho · Người viết: Nguyễn Tiến Dũng
-- Gồm cả các ca RB2 (mở phiên, ghi gọi món; trigger phần Nhân, mã 50111).
-- Dữ liệu mẫu dùng trong phần này (nhóm 4 của 02_du_lieu.sql):
--   Phiên 1-6 đã thanh toán (phiên 4 chuyển bàn), phiên 7-8 đã kết thúc chưa có hóa đơn,
--   phiên 9 (bàn 2) và 10 (bàn 9) đang chơi; bàn 11 đang bảo trì; mặt hàng 4 (Red Bull) còn 3,
--   mặt hàng 9 ngừng bán; nhân viên 8 đã nghỉ và tài khoản bị khóa.
-- ############################################################################

PRINT N'';
PRINT N'############ PHẦN 3. RB7-RB10 VÀ fn_DuBaoSoNgayTonKho · Người viết: Nguyễn Tiến Dũng ############';
GO

SET NOCOUNT ON;
GO

IF OBJECT_ID(N'tempdb..#KetQuaDung') IS NOT NULL DROP TABLE #KetQuaDung;
CREATE TABLE #KetQuaDung
(
    STT     INT IDENTITY(1,1) PRIMARY KEY,
    CaThu   NVARCHAR(120),
    MaLoi   INT NULL,
    ThongBao NVARCHAR(4000) NULL,
    KetQua  NVARCHAR(20)
);
GO

PRINT N'PHẦN 1: RB2 - NHÂN VIÊN ĐÃ NGHỈ HOẶC TÀI KHOẢN BỊ KHÓA';
GO

-- RB2-A: nhân viên 8 mở phiên. Mong đợi: lỗi 50111
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.PHIEN_CHOI (GioBatDau, MaNVMoPhien) VALUES ('2025-10-25 16:00:00', 8);
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB2-A: nhân viên nghỉ mở phiên', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB2-A: nhân viên nghỉ mở phiên', @MaLoi, @Loi, CASE WHEN @MaLoi = 50111 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB2-B: nhân viên 8 ghi gọi món vào phiên đang chơi. Mong đợi: lỗi 50111
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.DONG_GOI_MON (MaPhien, SoThuTuDong, ThoiDiemGoi, SoLuong, DonGiaTaiThoiDiemGoi, MaMatHang, MaNVGhiNhan)
    VALUES (10, 3, '2025-10-25 16:00:00', 1, 10000, 1, 8);
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB2-B: nhân viên nghỉ ghi gọi món', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB2-B: nhân viên nghỉ ghi gọi món', @MaLoi, @Loi, CASE WHEN @MaLoi = 50111 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

PRINT N'PHẦN 2: RB7 - SỬ DỤNG BÀN';
GO

-- RB7-A: mở đoạn trên bàn 11 đang bảo trì. Mong đợi: lỗi 50471
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.PHIEN_CHOI (GioBatDau, MaNVMoPhien) VALUES ('2025-10-25 16:00:00', 3);
    DECLARE @P INT = SCOPE_IDENTITY();
    INSERT dbo.DOAN_SU_DUNG_BAN (MaPhien, SoThuTuDoan, GioBatDauDung, GioKetThucDung, DonGiaApDung, MaBan, MaLoaiBan, SoThuTuKhung)
    VALUES (@P, 1, '2025-10-25 16:00:00', NULL, 85000, 11, 1, 4);
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB7-A: mở đoạn trên bàn đang bảo trì', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB7-A: mở đoạn trên bàn đang bảo trì', @MaLoi, @Loi, CASE WHEN @MaLoi = 50471 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB7-B: thêm đoạn kết thúc sau giờ kết thúc của phiên 8 (09:30 - 11:00). Mong đợi: lỗi 50472
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.DOAN_SU_DUNG_BAN (MaPhien, SoThuTuDoan, GioBatDauDung, GioKetThucDung, DonGiaApDung, MaBan, MaLoaiBan, SoThuTuKhung)
    VALUES (8, 2, '2025-10-25 11:00:00', '2025-10-25 11:30:00', 160000, 10, 5, 4);
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB7-B: đoạn ngoài thời gian của phiên', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB7-B: đoạn ngoài thời gian của phiên', @MaLoi, @Loi, CASE WHEN @MaLoi = 50472 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB7-C: phiên 9 đang có đoạn mở ở bàn 2, mở thêm đoạn ở bàn 10 chồng thời gian. Mong đợi: lỗi 50473
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.DOAN_SU_DUNG_BAN (MaPhien, SoThuTuDoan, GioBatDauDung, GioKetThucDung, DonGiaApDung, MaBan, MaLoaiBan, SoThuTuKhung)
    VALUES (9, 2, '2025-10-25 15:30:00', NULL, 160000, 10, 5, 4);
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB7-C: hai đoạn của một phiên chồng lấn', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB7-C: hai đoạn của một phiên chồng lấn', @MaLoi, @Loi, CASE WHEN @MaLoi = 50473 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB7-D: bàn 2 đang có đoạn diễn ra, phiên mới mở thêm đoạn trên bàn 2.
-- Mong đợi: lỗi 2601 (unique index UQ_DoanSuDungBan_BanDangDung chặn trước) hoặc 50474
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.PHIEN_CHOI (GioBatDau, MaNVMoPhien) VALUES ('2025-10-25 16:00:00', 3);
    DECLARE @P INT = SCOPE_IDENTITY();
    INSERT dbo.DOAN_SU_DUNG_BAN (MaPhien, SoThuTuDoan, GioBatDauDung, GioKetThucDung, DonGiaApDung, MaBan, MaLoaiBan, SoThuTuKhung)
    VALUES (@P, 1, '2025-10-25 16:00:00', NULL, 85000, 2, 1, 4);
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB7-D: một bàn hai đoạn đang diễn ra', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB7-D: một bàn hai đoạn đang diễn ra', @MaLoi, @Loi, CASE WHEN @MaLoi IN (2601, 50474) THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB7-E: bàn 1 đã có đoạn 09:05 - 11:20 ngày 20/10 (phiên 2), phiên mới dùng bàn 1 lúc 10:00 - 10:30. Mong đợi: lỗi 50474
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.PHIEN_CHOI (GioBatDau, MaNVMoPhien) VALUES ('2025-10-20 10:00:00', 3);
    DECLARE @P INT = SCOPE_IDENTITY();
    INSERT dbo.DOAN_SU_DUNG_BAN (MaPhien, SoThuTuDoan, GioBatDauDung, GioKetThucDung, DonGiaApDung, MaBan, MaLoaiBan, SoThuTuKhung)
    VALUES (@P, 1, '2025-10-20 10:00:00', '2025-10-20 10:30:00', 60000, 1, 1, 1);
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB7-E: bàn thuộc hai đoạn chồng lấn', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB7-E: bàn thuộc hai đoạn chồng lấn', @MaLoi, @Loi, CASE WHEN @MaLoi = 50474 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB7-F: dời giờ bắt đầu phiên 9 sang 15:30, sau giờ bắt đầu đoạn 15:00. Mong đợi: lỗi 50475
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.PHIEN_CHOI SET GioBatDau = '2025-10-25 15:30:00' WHERE MaPhien = 9;
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB7-F: sửa giờ phiên làm đoạn rơi ra ngoài', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB7-F: sửa giờ phiên làm đoạn rơi ra ngoài', @MaLoi, @Loi, CASE WHEN @MaLoi = 50475 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB7-G: trạng thái bàn tự đổi. Mở đoạn trên bàn 1 thì bàn 1 'Đang chơi', đóng đoạn thì bàn 1 'Trống'
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @TruocMo NVARCHAR(30), @SauMo NVARCHAR(30), @SauDong NVARCHAR(30);
    SELECT @TruocMo = TrangThai FROM dbo.BAN WHERE MaBan = 1;
    INSERT dbo.PHIEN_CHOI (GioBatDau, MaNVMoPhien) VALUES ('2025-10-25 16:00:00', 3);
    DECLARE @P INT = SCOPE_IDENTITY();
    INSERT dbo.DOAN_SU_DUNG_BAN (MaPhien, SoThuTuDoan, GioBatDauDung, GioKetThucDung, DonGiaApDung, MaBan, MaLoaiBan, SoThuTuKhung)
    VALUES (@P, 1, '2025-10-25 16:00:00', NULL, 85000, 1, 1, 4);
    SELECT @SauMo = TrangThai FROM dbo.BAN WHERE MaBan = 1;
    UPDATE dbo.DOAN_SU_DUNG_BAN SET GioKetThucDung = '2025-10-25 16:30:00' WHERE MaPhien = @P AND SoThuTuDoan = 1;
    SELECT @SauDong = TrangThai FROM dbo.BAN WHERE MaBan = 1;
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB7-G: trạng thái bàn theo đoạn sử dụng', NULL,
            N'Trước: ' + @TruocMo + N' | Mở đoạn: ' + @SauMo + N' | Đóng đoạn: ' + @SauDong,
            CASE WHEN @SauMo = N'Đang chơi' AND @SauDong = N'Trống' THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB7-G: trạng thái bàn theo đoạn sử dụng', @MaLoi, @Loi, N'CẦN KIỂM TRA');
END CATCH;
GO

-- RB7-H: chuyển bàn. Phiên 9 đóng đoạn ở bàn 2 lúc 15:45 và mở đoạn mới ở bàn 1 đúng lúc đó
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.DOAN_SU_DUNG_BAN SET GioKetThucDung = '2025-10-25 15:45:00' WHERE MaPhien = 9 AND SoThuTuDoan = 1;
    INSERT dbo.DOAN_SU_DUNG_BAN (MaPhien, SoThuTuDoan, GioBatDauDung, GioKetThucDung, DonGiaApDung, MaBan, MaLoaiBan, SoThuTuKhung)
    VALUES (9, 2, '2025-10-25 15:45:00', NULL, 85000, 1, 1, 4);
    DECLARE @Ban2 NVARCHAR(30), @Ban1 NVARCHAR(30);
    SELECT @Ban2 = TrangThai FROM dbo.BAN WHERE MaBan = 2;
    SELECT @Ban1 = TrangThai FROM dbo.BAN WHERE MaBan = 1;
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB7-H: chuyển bàn nối liền', NULL, N'Bàn 2: ' + @Ban2 + N' | Bàn 1: ' + @Ban1,
            CASE WHEN @Ban2 = N'Trống' AND @Ban1 = N'Đang chơi' THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB7-H: chuyển bàn nối liền', @MaLoi, @Loi, N'CẦN KIỂM TRA');
END CATCH;
GO

PRINT N'PHẦN 3: RB8 - ĐƠN GIÁ ÁP DỤNG VÀ CHỐT GIÁ';
GO

-- RB8-A: bàn 1 thuộc loại 1 nhưng đoạn áp dụng khung giá của loại 2. Mong đợi: lỗi 50481
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.PHIEN_CHOI (GioBatDau, MaNVMoPhien) VALUES ('2025-10-25 16:00:00', 3);
    DECLARE @P INT = SCOPE_IDENTITY();
    INSERT dbo.DOAN_SU_DUNG_BAN (MaPhien, SoThuTuDoan, GioBatDauDung, GioKetThucDung, DonGiaApDung, MaBan, MaLoaiBan, SoThuTuKhung)
    VALUES (@P, 1, '2025-10-25 16:00:00', NULL, 110000, 1, 2, 4);
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB8-A: khung giá sai loại bàn', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB8-A: khung giá sai loại bàn', @MaLoi, @Loi, CASE WHEN @MaLoi = 50481 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB8-B: thứ Bảy 25/10 nhưng dùng khung giá 'Ngày thường'. Mong đợi: lỗi 50482
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.PHIEN_CHOI (GioBatDau, MaNVMoPhien) VALUES ('2025-10-25 10:00:00', 3);
    DECLARE @P INT = SCOPE_IDENTITY();
    INSERT dbo.DOAN_SU_DUNG_BAN (MaPhien, SoThuTuDoan, GioBatDauDung, GioKetThucDung, DonGiaApDung, MaBan, MaLoaiBan, SoThuTuKhung)
    VALUES (@P, 1, '2025-10-25 10:00:00', NULL, 60000, 3, 1, 1);
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB8-B: khung giá sai loại ngày', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB8-B: khung giá sai loại ngày', @MaLoi, @Loi, CASE WHEN @MaLoi = 50482 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB8-C: đoạn 17:30 - 18:30 đi qua mốc 18:00 của khung cuối tuần. Mong đợi: lỗi 50483
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.PHIEN_CHOI (GioBatDau, MaNVMoPhien) VALUES ('2025-10-25 17:30:00', 3);
    DECLARE @P INT = SCOPE_IDENTITY();
    INSERT dbo.DOAN_SU_DUNG_BAN (MaPhien, SoThuTuDoan, GioBatDauDung, GioKetThucDung, DonGiaApDung, MaBan, MaLoaiBan, SoThuTuKhung)
    VALUES (@P, 1, '2025-10-25 17:30:00', '2025-10-25 18:30:00', 85000, 1, 1, 4);
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB8-C: đoạn đi qua mốc đổi khung giá', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB8-C: đoạn đi qua mốc đổi khung giá', @MaLoi, @Loi, CASE WHEN @MaLoi = 50483 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB8-D: đơn giá áp dụng 99.999 khác đơn giá khung (85.000). Mong đợi: lỗi 50484
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.PHIEN_CHOI (GioBatDau, MaNVMoPhien) VALUES ('2025-10-25 16:00:00', 3);
    DECLARE @P INT = SCOPE_IDENTITY();
    INSERT dbo.DOAN_SU_DUNG_BAN (MaPhien, SoThuTuDoan, GioBatDauDung, GioKetThucDung, DonGiaApDung, MaBan, MaLoaiBan, SoThuTuKhung)
    VALUES (@P, 1, '2025-10-25 16:00:00', NULL, 99999, 1, 1, 4);
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB8-D: đơn giá khác đơn giá khung', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB8-D: đơn giá khác đơn giá khung', @MaLoi, @Loi, CASE WHEN @MaLoi = 50484 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB8-E: sửa đơn giá của đoạn đã ghi. Mong đợi: lỗi 50485
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.DOAN_SU_DUNG_BAN SET DonGiaApDung = 90000 WHERE MaPhien = 9 AND SoThuTuDoan = 1;
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB8-E: sửa đơn giá đã chốt', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB8-E: sửa đơn giá đã chốt', @MaLoi, @Loi, CASE WHEN @MaLoi = 50485 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB8-F: kết thúc phiên 9 khi đoạn còn mở. Mong đợi: lỗi 50486
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.PHIEN_CHOI SET GioKetThuc = '2025-10-25 17:00:00', TrangThai = N'Đã kết thúc' WHERE MaPhien = 9;
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB8-F: kết thúc phiên khi còn đoạn mở', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB8-F: kết thúc phiên khi còn đoạn mở', @MaLoi, @Loi, CASE WHEN @MaLoi = 50486 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB8-G: đoạn của phiên 9 đóng lúc 16:00 nhưng phiên kết thúc lúc 17:00 (không phủ kín). Mong đợi: lỗi 50487
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.DOAN_SU_DUNG_BAN SET GioKetThucDung = '2025-10-25 16:00:00' WHERE MaPhien = 9 AND SoThuTuDoan = 1;
    UPDATE dbo.PHIEN_CHOI SET GioKetThuc = '2025-10-25 17:00:00', TrangThai = N'Đã kết thúc' WHERE MaPhien = 9;
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB8-G: các đoạn không phủ kín phiên', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB8-G: các đoạn không phủ kín phiên', @MaLoi, @Loi, CASE WHEN @MaLoi = 50487 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB8-H: kết thúc phiên đúng quy trình. Đóng đoạn rồi kết thúc phiên 9 cùng lúc 16:00, bàn 2 về 'Trống'
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.DOAN_SU_DUNG_BAN SET GioKetThucDung = '2025-10-25 16:00:00' WHERE MaPhien = 9 AND SoThuTuDoan = 1;
    UPDATE dbo.PHIEN_CHOI SET GioKetThuc = '2025-10-25 16:00:00', TrangThai = N'Đã kết thúc' WHERE MaPhien = 9;
    DECLARE @TrangThaiPhien NVARCHAR(50), @Ban2 NVARCHAR(30), @TienGio DECIMAL(18,2);
    SELECT @TrangThaiPhien = TrangThai FROM dbo.PHIEN_CHOI WHERE MaPhien = 9;
    SELECT @Ban2 = TrangThai FROM dbo.BAN WHERE MaBan = 2;
    SELECT @TienGio = TienGio FROM dbo.DOAN_SU_DUNG_BAN WHERE MaPhien = 9 AND SoThuTuDoan = 1;
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB8-H: kết thúc phiên đúng quy trình', NULL,
            N'Phiên: ' + @TrangThaiPhien + N' | Bàn 2: ' + @Ban2 + N' | TienGio đoạn 1: ' + CAST(@TienGio AS NVARCHAR(30)),
            CASE WHEN @TrangThaiPhien = N'Đã kết thúc' AND @Ban2 = N'Trống' AND @TienGio = 85000 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB8-H: kết thúc phiên đúng quy trình', @MaLoi, @Loi, N'CẦN KIỂM TRA');
END CATCH;
GO

PRINT N'PHẦN 4: RB9 - CÁCH TÍNH TIỀN GIỜ';
GO

-- RB9: phiên 4 có 2 đoạn: 70 phút x 130.000 và 90 phút x 120.000 mỗi giờ.
-- Tiền giờ từng đoạn không làm tròn, tổng 331.666,67 làm tròn thành 331.667 và khớp TienGioChoi của hóa đơn
SELECT N'RB9: tiền giờ phiên 4' AS CaThu,
       d.SoThuTuDoan, d.ThoiLuong AS ThoiLuongGiay, d.DonGiaApDung, d.TienGio
FROM dbo.DOAN_SU_DUNG_BAN AS d
WHERE d.MaPhien = 4
ORDER BY d.SoThuTuDoan;

INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
SELECT N'RB9: tổng tiền giờ phiên 4 làm tròn khớp hóa đơn', NULL,
       N'Tổng đoạn làm tròn: ' + CAST(CAST(ROUND(SUM(d.TienGio), 0) AS DECIMAL(18,0)) AS NVARCHAR(30))
       + N' | TienGioChoi hóa đơn: ' + CAST(CAST(hd.TienGioChoi AS DECIMAL(18,0)) AS NVARCHAR(30)),
       CASE WHEN ROUND(SUM(d.TienGio), 0) = hd.TienGioChoi AND hd.TienGioChoi = 331667 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END
FROM dbo.DOAN_SU_DUNG_BAN AS d
JOIN dbo.HOA_DON AS hd ON hd.MaPhien = d.MaPhien
WHERE d.MaPhien = 4
GROUP BY hd.TienGioChoi;
GO

PRINT N'PHẦN 5: RB10 - GỌI MÓN VÀ TRỪ KHO';
GO

-- RB10-A: gọi mặt hàng 9 đang ngừng bán (tạm đặt tồn 10 để chỉ còn lỗi này). Mong đợi: lỗi 50401
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.MAT_HANG SET SoLuongTon = 10 WHERE MaMatHang = 9;
    INSERT dbo.DONG_GOI_MON (MaPhien, SoThuTuDong, ThoiDiemGoi, SoLuong, DonGiaTaiThoiDiemGoi, MaMatHang, MaNVGhiNhan)
    VALUES (10, 3, '2025-10-25 16:00:00', 1, 20000, 9, 5);
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB10-A: gọi mặt hàng ngừng bán', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB10-A: gọi mặt hàng ngừng bán', @MaLoi, @Loi, CASE WHEN @MaLoi = 50401 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB10-B: gọi món vào phiên 8 đã kết thúc. Mong đợi: lỗi 50402
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.DONG_GOI_MON (MaPhien, SoThuTuDong, ThoiDiemGoi, SoLuong, DonGiaTaiThoiDiemGoi, MaMatHang, MaNVGhiNhan)
    VALUES (8, 2, '2025-10-25 10:30:00', 1, 10000, 1, 5);
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB10-B: gọi món vào phiên đã kết thúc', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB10-B: gọi món vào phiên đã kết thúc', @MaLoi, @Loi, CASE WHEN @MaLoi = 50402 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB10-C: đơn giá 9.999 khác đơn giá niêm yết 10.000. Mong đợi: lỗi 50403
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.DONG_GOI_MON (MaPhien, SoThuTuDong, ThoiDiemGoi, SoLuong, DonGiaTaiThoiDiemGoi, MaMatHang, MaNVGhiNhan)
    VALUES (10, 3, '2025-10-25 16:00:00', 1, 9999, 1, 5);
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB10-C: đơn giá khác giá niêm yết', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB10-C: đơn giá khác giá niêm yết', @MaLoi, @Loi, CASE WHEN @MaLoi = 50403 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB10-D: ghi dòng gọi món mới với trạng thái 'Đã hủy'. Mong đợi: lỗi 50404
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.DONG_GOI_MON (MaPhien, SoThuTuDong, ThoiDiemGoi, SoLuong, DonGiaTaiThoiDiemGoi, TrangThaiPhucVu, MaMatHang, MaNVGhiNhan)
    VALUES (10, 3, '2025-10-25 16:00:00', 1, 10000, N'Đã hủy', 1, 5);
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB10-D: dòng gọi món mới đã hủy', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB10-D: dòng gọi món mới đã hủy', @MaLoi, @Loi, CASE WHEN @MaLoi = 50404 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB10-E: gọi 4 Red Bull trong khi chỉ còn 3. Mong đợi: lỗi 50408
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.DONG_GOI_MON (MaPhien, SoThuTuDong, ThoiDiemGoi, SoLuong, DonGiaTaiThoiDiemGoi, MaMatHang, MaNVGhiNhan)
    VALUES (10, 3, '2025-10-25 16:00:00', 4, 20000, 4, 5);
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB10-E: gọi vượt số lượng tồn', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB10-E: gọi vượt số lượng tồn', @MaLoi, @Loi, CASE WHEN @MaLoi = 50408 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB10-F: gọi 2 Red Bull thì tồn 3 giảm còn 1; hủy dòng đang chờ chế biến thì tồn hoàn lại 3
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @Ton0 INT, @Ton1 INT, @Ton2 INT;
    SELECT @Ton0 = SoLuongTon FROM dbo.MAT_HANG WHERE MaMatHang = 4;
    INSERT dbo.DONG_GOI_MON (MaPhien, SoThuTuDong, ThoiDiemGoi, SoLuong, DonGiaTaiThoiDiemGoi, MaMatHang, MaNVGhiNhan)
    VALUES (10, 3, '2025-10-25 16:00:00', 2, 20000, 4, 5);
    SELECT @Ton1 = SoLuongTon FROM dbo.MAT_HANG WHERE MaMatHang = 4;
    UPDATE dbo.DONG_GOI_MON SET TrangThaiPhucVu = N'Đã hủy' WHERE MaPhien = 10 AND SoThuTuDong = 3;
    SELECT @Ton2 = SoLuongTon FROM dbo.MAT_HANG WHERE MaMatHang = 4;
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB10-F: trừ kho khi gọi, hoàn kho khi hủy', NULL,
            N'Tồn: ' + CAST(@Ton0 AS NVARCHAR(10)) + N' -> ' + CAST(@Ton1 AS NVARCHAR(10)) + N' -> ' + CAST(@Ton2 AS NVARCHAR(10)),
            CASE WHEN @Ton0 = 3 AND @Ton1 = 1 AND @Ton2 = 3 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB10-F: trừ kho khi gọi, hoàn kho khi hủy', @MaLoi, @Loi, N'CẦN KIỂM TRA');
END CATCH;
GO

-- RB10-G: xóa dòng gọi món. Mong đợi: lỗi 50405
BEGIN TRY
    BEGIN TRANSACTION;
    DELETE FROM dbo.DONG_GOI_MON WHERE MaPhien = 10 AND SoThuTuDong = 1;
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB10-G: xóa dòng gọi món', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB10-G: xóa dòng gọi món', @MaLoi, @Loi, CASE WHEN @MaLoi = 50405 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB10-H: sửa số lượng của dòng đã ghi. Mong đợi: lỗi 50406
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.DONG_GOI_MON SET SoLuong = 5 WHERE MaPhien = 10 AND SoThuTuDong = 1;
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB10-H: sửa số lượng dòng đã ghi', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB10-H: sửa số lượng dòng đã ghi', @MaLoi, @Loi, CASE WHEN @MaLoi = 50406 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- RB10-I: hủy dòng đã phục vụ (phiên 9, dòng 1). Mong đợi: lỗi 50407
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.DONG_GOI_MON SET TrangThaiPhucVu = N'Đã hủy' WHERE MaPhien = 9 AND SoThuTuDong = 1;
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB10-I: hủy dòng đã phục vụ', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'RB10-I: hủy dòng đã phục vụ', @MaLoi, @Loi, CASE WHEN @MaLoi = 50407 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

PRINT N'PHẦN 6: HÀM fn_DuBaoSoNgayTonKho (CON TRỎ, KỲ XÉT 7 NGÀY KẾT THÚC NGÀY 25/10/2025)';
GO

-- Dự báo số ngày còn bán được của từng mặt hàng; số âm là mã lỗi (-3: ngừng bán, -4: không có lịch sử bán)
SELECT mh.MaMatHang, mh.TenMatHang, mh.SoLuongTon,
       dbo.fn_DuBaoSoNgayTonKho(mh.MaMatHang, 7, NULL) AS SoNgayDuBao
FROM dbo.MAT_HANG AS mh
ORDER BY CASE WHEN dbo.fn_DuBaoSoNgayTonKho(mh.MaMatHang, 7, NULL) < 0 THEN 1 ELSE 0 END,
         dbo.fn_DuBaoSoNgayTonKho(mh.MaMatHang, 7, NULL), mh.MaMatHang;
GO

INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
SELECT v.CaThu, NULL,
       N'Mong đợi: ' + CAST(v.MongDoi AS NVARCHAR(20)) + N' | Hàm trả: ' + CAST(dbo.fn_DuBaoSoNgayTonKho(v.MaMatHang, v.SoNgay, v.NgayTC) AS NVARCHAR(20)),
       CASE WHEN dbo.fn_DuBaoSoNgayTonKho(v.MaMatHang, v.SoNgay, v.NgayTC) = v.MongDoi THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END
FROM (VALUES
    (N'HAM-A: thuê gậy, tồn 8, bán 2 trong 7 ngày',        13,   7, CAST(NULL AS DATE), CAST(28.0   AS DECIMAL(18,1))),
    (N'HAM-B: bia Tiger, tồn 132, bán 12 trong 7 ngày',     7,   7, CAST(NULL AS DATE), CAST(77.0   AS DECIMAL(18,1))),
    (N'HAM-C: bia Tiger, kỳ xét 3 ngày (bán 6)',            7,   3, CAST(NULL AS DATE), CAST(66.0   AS DECIMAL(18,1))),
    (N'HAM-D: bia Tiger, ngày tham chiếu 22/10 (bán 6)',    7,   4, CAST('2025-10-22' AS DATE), CAST(88.0 AS DECIMAL(18,1))),
    (N'HAM-E: mã mặt hàng không tồn tại',                 9999,  7, CAST(NULL AS DATE), CAST(-1.0   AS DECIMAL(18,1))),
    (N'HAM-F: số ngày xét bằng 0',                           1,   0, CAST(NULL AS DATE), CAST(-2.0   AS DECIMAL(18,1))),
    (N'HAM-G: số ngày xét vượt 365',                         1, 366, CAST(NULL AS DATE), CAST(-2.0   AS DECIMAL(18,1))),
    (N'HAM-H: mặt hàng 9 đã ngừng bán',                      9,   7, CAST(NULL AS DATE), CAST(-3.0   AS DECIMAL(18,1))),
    (N'HAM-I: Red Bull không có lịch sử bán trong kỳ',       4,   7, CAST(NULL AS DATE), CAST(-4.0   AS DECIMAL(18,1)))
) AS v(CaThu, MaMatHang, SoNgay, NgayTC, MongDoi);
GO

-- HAM-J: tồn bằng 0 thì dự báo 0 ngày (tạm đặt tồn của Aquafina bằng 0, rồi ROLLBACK)
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.MAT_HANG SET SoLuongTon = 0 WHERE MaMatHang = 1;
    DECLARE @KetQua DECIMAL(18,1) = dbo.fn_DuBaoSoNgayTonKho(1, 7, NULL);
    ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'HAM-J: hết hàng thì dự báo 0 ngày', NULL, N'Hàm trả: ' + CAST(@KetQua AS NVARCHAR(20)),
            CASE WHEN @KetQua = 0 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER(), @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT #KetQuaDung (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'HAM-J: hết hàng thì dự báo 0 ngày', @MaLoi, @Loi, N'CẦN KIỂM TRA');
END CATCH;
GO

PRINT N'TỔNG HỢP KẾT QUẢ';
GO

SELECT STT, CaThu, MaLoi, ThongBao, KetQua FROM #KetQuaDung ORDER BY STT;

SELECT SUM(CASE WHEN KetQua = N'ĐẠT' THEN 1 ELSE 0 END) AS SoCaDat,
       SUM(CASE WHEN KetQua <> N'ĐẠT' THEN 1 ELSE 0 END) AS SoCaCanKiemTra,
       COUNT(*) AS TongSoCa
FROM #KetQuaDung;
GO


-- ############################################################################
-- PHẦN 4. RB11-RB14, TRIGGER 2 VÀ sp_ThongKeDoanhThu · Người viết: Phạm Phúc Khang
-- Mỗi ca in một bảng kết quả (DAT / CAN KIEM TRA) ở tab Results.
-- Cần dữ liệu mẫu: phiếu nhập có chi tiết; hóa đơn, phiên đã thanh toán; phiên 7 hoặc 8 đã kết thúc chưa có hóa đơn.
-- ############################################################################

PRINT N'';
PRINT N'############ PHẦN 4. RB11-RB14, TRIGGER 2 VÀ sp_ThongKeDoanhThu · Người viết: Phạm Phúc Khang ############';
GO

SELECT
    name AS TenTrigger,
    OBJECT_NAME(parent_id) AS Bang,
    is_disabled AS BiVoHieuHoa
FROM sys.triggers
WHERE name LIKE N'%[_]RB1[1-4][_]%'   -- tên trigger dạng trg_<BẢNG>_RB11_..., trg_<BẢNG>_RB12_RB14_...
ORDER BY name;
GO

-- ============================================================================
-- RB11-A | CAP NHAT CHI TIET NHAP: TONG TIEN VA TON KHO TU DONG DOI (TRIGGER 2)
-- Mong doi: TongTien bang SUM(SoLuongNhap * DonGiaNhap), SoLuongTon tang 1.
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @Phieu INT, @Hang INT;
    DECLARE @TongCu DECIMAL(18,2), @TonCu INT, @TonMoi INT;
    SELECT TOP (1) @Phieu = ct.MaPhieuNhap, @Hang = ct.MaMatHang
    FROM dbo.CHI_TIET_NHAP AS ct ORDER BY ct.MaPhieuNhap,ct.MaMatHang;
    IF @Phieu IS NULL THROW 50591, N'Khong co chi tiet nhap de demo.', 1;
    SELECT @TongCu = TongTien FROM dbo.PHIEU_NHAP WHERE MaPhieuNhap = @Phieu;
    SELECT @TonCu = SoLuongTon FROM dbo.MAT_HANG WHERE MaMatHang = @Hang;

    UPDATE dbo.CHI_TIET_NHAP
    SET SoLuongNhap = SoLuongNhap + 1,
        DonGiaNhap = DonGiaNhap + 1000
    WHERE MaPhieuNhap = @Phieu AND MaMatHang = @Hang;

    SELECT @TonMoi = SoLuongTon FROM dbo.MAT_HANG WHERE MaMatHang = @Hang;
    SELECT N'RB11-A - TongTien va TonKho' AS CaThu,
           @Phieu AS MaPhieuNhap, @Hang AS MaMatHang,
           @TongCu AS TongTienTruoc, pn.TongTien AS TongTienSau,
           x.TongTinhLai, @TonCu AS TonTruoc, @TonMoi AS TonSau,
           CASE WHEN pn.TongTien = x.TongTinhLai AND pn.TongTien <> @TongCu
                     AND @TonMoi = @TonCu + 1
                THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua
    FROM dbo.PHIEU_NHAP AS pn
    CROSS APPLY (
        SELECT COALESCE(SUM(CAST(c.SoLuongNhap AS DECIMAL(18,2))*c.DonGiaNhap),0)
               AS TongTinhLai
        FROM dbo.CHI_TIET_NHAP AS c WHERE c.MaPhieuNhap = pn.MaPhieuNhap
    ) AS x
    WHERE pn.MaPhieuNhap = @Phieu;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB11-A - TongTien va TonKho' AS CaThu,
           ERROR_NUMBER() AS MaLoi, @Loi AS ThongBao, N'CAN KIEM TRA' AS KetQua;
END CATCH;
GO

-- ============================================================================
-- RB11-B - Ngay nhap o tuong lai
-- Mong đợi: lỗi 547 từ CHECK CK_PhieuNhap_NgayNhap (ngày nhập do CHECK kiểm, trigger không kiểm lại); tất cả thay đổi đều được ROLLBACK
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @P INT;
    SELECT TOP (1) @P = MaPhieuNhap FROM dbo.PHIEU_NHAP ORDER BY MaPhieuNhap;
    IF @P IS NULL THROW 50591, N'Khong co phieu nhap de demo.', 1;
    UPDATE dbo.PHIEU_NHAP
    SET NgayNhap = DATEADD(DAY, 1, CAST(GETDATE() AS DATE))
    WHERE MaPhieuNhap = @P;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB11-B - Ngay nhap o tuong lai' AS CaThu, CAST(NULL AS INT) AS MaLoi,
           N'Lenh sai khong bi chan' AS ThongBao, N'KHONG DAT' AS KetQua;
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER();
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB11-B - Ngay nhap o tuong lai' AS CaThu, @MaLoi AS MaLoi,
           @Loi AS ThongBao,
           CASE
    WHEN ERROR_NUMBER() = 547 AND ERROR_MESSAGE() LIKE N'%CK_PhieuNhap_NgayNhap%'
    THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua
END CATCH;
GO

-- ============================================================================
-- RB11-C - Sua TongTien truc tiep
-- Mong doi: loi 50514; tat ca thay doi duoc ROLLBACK.
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @P INT;
    SELECT TOP (1) @P = MaPhieuNhap FROM dbo.PHIEU_NHAP ORDER BY MaPhieuNhap;
    IF @P IS NULL THROW 50591, N'Khong co phieu nhap de demo.', 1;
    UPDATE dbo.PHIEU_NHAP SET TongTien = TongTien + 1000
    WHERE MaPhieuNhap = @P;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB11-C - Sua TongTien truc tiep' AS CaThu, CAST(NULL AS INT) AS MaLoi,
           N'Lenh sai khong bi chan' AS ThongBao, N'KHONG DAT' AS KetQua;
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER();
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB11-C - Sua TongTien truc tiep' AS CaThu, @MaLoi AS MaLoi,
           @Loi AS ThongBao,
           CASE WHEN @MaLoi = 50514 THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua;
END CATCH;
GO

-- ============================================================================
-- RB11-D - Nhan vien khong co quyen nhap
-- Mong doi: loi 50512; tat ca thay doi duoc ROLLBACK.
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @P INT;
    SELECT TOP (1) @P = MaPhieuNhap FROM dbo.PHIEU_NHAP ORDER BY MaPhieuNhap;
    IF @P IS NULL THROW 50591, N'Khong co phieu nhap de demo.', 1;
    -- NV 3 la Thu ngan trong bo du lieu mau.
    UPDATE dbo.PHIEU_NHAP SET MaNVLap = 3 WHERE MaPhieuNhap = @P;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB11-D - Nhan vien khong co quyen nhap' AS CaThu, CAST(NULL AS INT) AS MaLoi,
           N'Lenh sai khong bi chan' AS ThongBao, N'KHONG DAT' AS KetQua;
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER();
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB11-D - Nhan vien khong co quyen nhap' AS CaThu, @MaLoi AS MaLoi,
           @Loi AS ThongBao,
           CASE WHEN @MaLoi = 50512 THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua;
END CATCH;
GO

-- ============================================================================
-- RB12-A - Nhan vien lap hoa don sai vai tro
-- Mong doi: loi 50522; tat ca thay doi duoc ROLLBACK.
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;

    -- NV 7 la Thu kho, khong duoc lap hoa don.
    UPDATE dbo.HOA_DON SET MaNVLap = 7 WHERE MaHoaDon = 1;
    IF @@ROWCOUNT = 0 THROW 50592, N'Khong co hoa don 1.', 1;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB12-A - Nhan vien lap hoa don sai vai tro' AS CaThu, CAST(NULL AS INT) AS MaLoi,
           N'Lenh sai khong bi chan' AS ThongBao, N'KHONG DAT' AS KetQua;
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER();
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB12-A - Nhan vien lap hoa don sai vai tro' AS CaThu, @MaLoi AS MaLoi,
           @Loi AS ThongBao,
           CASE WHEN @MaLoi = 50522 THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua;
END CATCH;
GO

-- ============================================================================
-- RB12-B - Tien gio tren hoa don sai
-- Mong doi: loi 50525; tat ca thay doi duoc ROLLBACK.
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;
    -- Tao hoa don CHUA thanh toan cho mot phien da ket thuc, chua co hoa don.
    DECLARE @MaPhienTest INT, @MaHDTest INT;
    DECLARE @KetThuc DATETIME2, @TienGio DECIMAL(18,2),
            @TienMon DECIMAL(18,2), @Tong DECIMAL(18,2);
    SELECT TOP (1)
        @MaPhienTest = p.MaPhien,
        @KetThuc = p.GioKetThuc
    FROM dbo.PHIEN_CHOI AS p
    WHERE p.MaPhien IN (7,8)
      AND p.GioKetThuc IS NOT NULL
      AND p.TrangThai = N'Đã kết thúc'
      AND NOT EXISTS (SELECT 1 FROM dbo.HOA_DON AS hd WHERE hd.MaPhien = p.MaPhien)
      AND EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = p.MaPhien)
      AND NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d
                      WHERE d.MaPhien = p.MaPhien AND d.GioKetThucDung IS NULL)
    ORDER BY CASE WHEN p.MaPhien = 7 THEN 0 ELSE 1 END;
    IF @MaPhienTest IS NULL
        THROW 50595, N'Can phien 7 hoac 8 da ket thuc, chua co hoa don.', 1;

    SELECT @TienGio = CAST(ROUND(COALESCE(SUM(d.TienGio),0),0) AS DECIMAL(18,2))
    FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = @MaPhienTest;
    SELECT @TienMon = COALESCE(SUM(gm.ThanhTien),0)
    FROM dbo.DONG_GOI_MON AS gm
    WHERE gm.MaPhien = @MaPhienTest
      AND (gm.TrangThaiPhucVu IS NULL OR gm.TrangThaiPhucVu <> N'Đã hủy');
    SET @Tong = @TienGio + @TienMon;
    IF @Tong <= 100000
        THROW 50596, N'Tong tien phien thu phai tren 100000.', 1;

    INSERT INTO dbo.HOA_DON
      (ThoiDiemLap, TienGioChoi, TienMon, TienGiam, TongPhaiTra,
       DiemCong, TrangThaiThanhToan, MaPhien, MaNVLap, MaKM)
    VALUES
      (DATEADD(MINUTE,5,@KetThuc), @TienGio, @TienMon, 0, @Tong,
       0, N'Chưa thanh toán', @MaPhienTest, 3, NULL);
    SET @MaHDTest = CAST(SCOPE_IDENTITY() AS INT);

    -- Sua dong thoi TongPhaiTra de khong vi pham CHECK cong thuc truoc trigger.
    UPDATE dbo.HOA_DON
    SET TienGioChoi = TienGioChoi + 1000,
        TongPhaiTra = TongPhaiTra + 1000
    WHERE MaHoaDon = @MaHDTest;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB12-B - Tien gio tren hoa don sai' AS CaThu, CAST(NULL AS INT) AS MaLoi,
           N'Lenh sai khong bi chan' AS ThongBao, N'KHONG DAT' AS KetQua;
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER();
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB12-B - Tien gio tren hoa don sai' AS CaThu, @MaLoi AS MaLoi,
           @Loi AS ThongBao,
           CASE WHEN @MaLoi = 50525 THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua;
END CATCH;
GO

-- ============================================================================
-- RB12-C - Tien mon tren hoa don sai
-- Mong doi: loi 50526; tat ca thay doi duoc ROLLBACK.
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;
    -- Tao hoa don CHUA thanh toan cho mot phien da ket thuc, chua co hoa don.
    DECLARE @MaPhienTest INT, @MaHDTest INT;
    DECLARE @KetThuc DATETIME2, @TienGio DECIMAL(18,2),
            @TienMon DECIMAL(18,2), @Tong DECIMAL(18,2);
    SELECT TOP (1)
        @MaPhienTest = p.MaPhien,
        @KetThuc = p.GioKetThuc
    FROM dbo.PHIEN_CHOI AS p
    WHERE p.MaPhien IN (7,8)
      AND p.GioKetThuc IS NOT NULL
      AND p.TrangThai = N'Đã kết thúc'
      AND NOT EXISTS (SELECT 1 FROM dbo.HOA_DON AS hd WHERE hd.MaPhien = p.MaPhien)
      AND EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = p.MaPhien)
      AND NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d
                      WHERE d.MaPhien = p.MaPhien AND d.GioKetThucDung IS NULL)
    ORDER BY CASE WHEN p.MaPhien = 7 THEN 0 ELSE 1 END;
    IF @MaPhienTest IS NULL
        THROW 50595, N'Can phien 7 hoac 8 da ket thuc, chua co hoa don.', 1;

    SELECT @TienGio = CAST(ROUND(COALESCE(SUM(d.TienGio),0),0) AS DECIMAL(18,2))
    FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = @MaPhienTest;
    SELECT @TienMon = COALESCE(SUM(gm.ThanhTien),0)
    FROM dbo.DONG_GOI_MON AS gm
    WHERE gm.MaPhien = @MaPhienTest
      AND (gm.TrangThaiPhucVu IS NULL OR gm.TrangThaiPhucVu <> N'Đã hủy');
    SET @Tong = @TienGio + @TienMon;
    IF @Tong <= 100000
        THROW 50596, N'Tong tien phien thu phai tren 100000.', 1;

    INSERT INTO dbo.HOA_DON
      (ThoiDiemLap, TienGioChoi, TienMon, TienGiam, TongPhaiTra,
       DiemCong, TrangThaiThanhToan, MaPhien, MaNVLap, MaKM)
    VALUES
      (DATEADD(MINUTE,5,@KetThuc), @TienGio, @TienMon, 0, @Tong,
       0, N'Chưa thanh toán', @MaPhienTest, 3, NULL);
    SET @MaHDTest = CAST(SCOPE_IDENTITY() AS INT);

    UPDATE dbo.HOA_DON
    SET TienMon = TienMon + 1000,
        TongPhaiTra = TongPhaiTra + 1000
    WHERE MaHoaDon = @MaHDTest;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB12-C - Tien mon tren hoa don sai' AS CaThu, CAST(NULL AS INT) AS MaLoi,
           N'Lenh sai khong bi chan' AS ThongBao, N'KHONG DAT' AS KetQua;
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER();
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB12-C - Tien mon tren hoa don sai' AS CaThu, @MaLoi AS MaLoi,
           @Loi AS ThongBao,
           CASE WHEN @MaLoi = 50526 THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua;
END CATCH;
GO

-- ============================================================================
-- RB12-D - Sua du lieu gio khi da lap HD
-- Mong doi: loi 50527, hoac 50485 neu trigger RB8 cua Dung (doan da ghi chi duoc sua gio ket thuc)
-- chay truoc (thu tu cac trigger AFTER tren cung bang khong co dinh); tat ca thay doi duoc ROLLBACK.
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;
    -- Tao hoa don CHUA thanh toan cho mot phien da ket thuc, chua co hoa don.
    DECLARE @MaPhienTest INT, @MaHDTest INT;
    DECLARE @KetThuc DATETIME2, @TienGio DECIMAL(18,2),
            @TienMon DECIMAL(18,2), @Tong DECIMAL(18,2);
    SELECT TOP (1)
        @MaPhienTest = p.MaPhien,
        @KetThuc = p.GioKetThuc
    FROM dbo.PHIEN_CHOI AS p
    WHERE p.MaPhien IN (7,8)
      AND p.GioKetThuc IS NOT NULL
      AND p.TrangThai = N'Đã kết thúc'
      AND NOT EXISTS (SELECT 1 FROM dbo.HOA_DON AS hd WHERE hd.MaPhien = p.MaPhien)
      AND EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = p.MaPhien)
      AND NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d
                      WHERE d.MaPhien = p.MaPhien AND d.GioKetThucDung IS NULL)
    ORDER BY CASE WHEN p.MaPhien = 7 THEN 0 ELSE 1 END;
    IF @MaPhienTest IS NULL
        THROW 50595, N'Can phien 7 hoac 8 da ket thuc, chua co hoa don.', 1;

    SELECT @TienGio = CAST(ROUND(COALESCE(SUM(d.TienGio),0),0) AS DECIMAL(18,2))
    FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = @MaPhienTest;
    SELECT @TienMon = COALESCE(SUM(gm.ThanhTien),0)
    FROM dbo.DONG_GOI_MON AS gm
    WHERE gm.MaPhien = @MaPhienTest
      AND (gm.TrangThaiPhucVu IS NULL OR gm.TrangThaiPhucVu <> N'Đã hủy');
    SET @Tong = @TienGio + @TienMon;
    IF @Tong <= 100000
        THROW 50596, N'Tong tien phien thu phai tren 100000.', 1;

    INSERT INTO dbo.HOA_DON
      (ThoiDiemLap, TienGioChoi, TienMon, TienGiam, TongPhaiTra,
       DiemCong, TrangThaiThanhToan, MaPhien, MaNVLap, MaKM)
    VALUES
      (DATEADD(MINUTE,5,@KetThuc), @TienGio, @TienMon, 0, @Tong,
       0, N'Chưa thanh toán', @MaPhienTest, 3, NULL);
    SET @MaHDTest = CAST(SCOPE_IDENTITY() AS INT);

    UPDATE dbo.DOAN_SU_DUNG_BAN
    SET DonGiaApDung = DonGiaApDung + 1000
    WHERE MaPhien = @MaPhienTest;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB12-D - Sua du lieu gio khi da lap HD' AS CaThu, CAST(NULL AS INT) AS MaLoi,
           N'Lenh sai khong bi chan' AS ThongBao, N'KHONG DAT' AS KetQua;
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER();
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB12-D - Sua du lieu gio khi da lap HD' AS CaThu, @MaLoi AS MaLoi,
           @Loi AS ThongBao,
           CASE WHEN @MaLoi IN (50527, 50485) THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua;
END CATCH;
GO

-- ============================================================================
-- RB12-E - Sua du lieu mon khi da lap HD
-- Mong doi: loi 50528, hoac 50406 neu trigger RB10 cua Dung (dong goi mon da ghi chi doi trang thai)
-- chay truoc; tat ca thay doi duoc ROLLBACK.
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;
    -- Tao hoa don CHUA thanh toan cho mot phien da ket thuc, chua co hoa don.
    DECLARE @MaPhienTest INT, @MaHDTest INT;
    DECLARE @KetThuc DATETIME2, @TienGio DECIMAL(18,2),
            @TienMon DECIMAL(18,2), @Tong DECIMAL(18,2);
    SELECT TOP (1)
        @MaPhienTest = p.MaPhien,
        @KetThuc = p.GioKetThuc
    FROM dbo.PHIEN_CHOI AS p
    WHERE p.MaPhien IN (7,8)
      AND p.GioKetThuc IS NOT NULL
      AND p.TrangThai = N'Đã kết thúc'
      AND NOT EXISTS (SELECT 1 FROM dbo.HOA_DON AS hd WHERE hd.MaPhien = p.MaPhien)
      AND EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = p.MaPhien)
      AND NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d
                      WHERE d.MaPhien = p.MaPhien AND d.GioKetThucDung IS NULL)
    ORDER BY CASE WHEN p.MaPhien = 7 THEN 0 ELSE 1 END;
    IF @MaPhienTest IS NULL
        THROW 50595, N'Can phien 7 hoac 8 da ket thuc, chua co hoa don.', 1;

    SELECT @TienGio = CAST(ROUND(COALESCE(SUM(d.TienGio),0),0) AS DECIMAL(18,2))
    FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = @MaPhienTest;
    SELECT @TienMon = COALESCE(SUM(gm.ThanhTien),0)
    FROM dbo.DONG_GOI_MON AS gm
    WHERE gm.MaPhien = @MaPhienTest
      AND (gm.TrangThaiPhucVu IS NULL OR gm.TrangThaiPhucVu <> N'Đã hủy');
    SET @Tong = @TienGio + @TienMon;
    IF @Tong <= 100000
        THROW 50596, N'Tong tien phien thu phai tren 100000.', 1;

    INSERT INTO dbo.HOA_DON
      (ThoiDiemLap, TienGioChoi, TienMon, TienGiam, TongPhaiTra,
       DiemCong, TrangThaiThanhToan, MaPhien, MaNVLap, MaKM)
    VALUES
      (DATEADD(MINUTE,5,@KetThuc), @TienGio, @TienMon, 0, @Tong,
       0, N'Chưa thanh toán', @MaPhienTest, 3, NULL);
    SET @MaHDTest = CAST(SCOPE_IDENTITY() AS INT);

    IF NOT EXISTS (SELECT 1 FROM dbo.DONG_GOI_MON WHERE MaPhien = @MaPhienTest)
        THROW 50597, N'Phien thu khong co dong goi mon.', 1;
    UPDATE TOP (1) dbo.DONG_GOI_MON
    SET SoLuong = SoLuong + 1
    WHERE MaPhien = @MaPhienTest;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB12-E - Sua du lieu mon khi da lap HD' AS CaThu, CAST(NULL AS INT) AS MaLoi,
           N'Lenh sai khong bi chan' AS ThongBao, N'KHONG DAT' AS KetQua;
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER();
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB12-E - Sua du lieu mon khi da lap HD' AS CaThu, @MaLoi AS MaLoi,
           @Loi AS ThongBao,
           CASE WHEN @MaLoi IN (50528, 50406) THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua;
END CATCH;
GO

-- ============================================================================
-- RB13-A - Khuyen mai het han
-- Mong doi: loi 50531; tat ca thay doi duoc ROLLBACK.
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;
    -- Tao hoa don CHUA thanh toan cho mot phien da ket thuc, chua co hoa don.
    DECLARE @MaPhienTest INT, @MaHDTest INT;
    DECLARE @KetThuc DATETIME2, @TienGio DECIMAL(18,2),
            @TienMon DECIMAL(18,2), @Tong DECIMAL(18,2);
    SELECT TOP (1)
        @MaPhienTest = p.MaPhien,
        @KetThuc = p.GioKetThuc
    FROM dbo.PHIEN_CHOI AS p
    WHERE p.MaPhien IN (7,8)
      AND p.GioKetThuc IS NOT NULL
      AND p.TrangThai = N'Đã kết thúc'
      AND NOT EXISTS (SELECT 1 FROM dbo.HOA_DON AS hd WHERE hd.MaPhien = p.MaPhien)
      AND EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = p.MaPhien)
      AND NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d
                      WHERE d.MaPhien = p.MaPhien AND d.GioKetThucDung IS NULL)
    ORDER BY CASE WHEN p.MaPhien = 7 THEN 0 ELSE 1 END;
    IF @MaPhienTest IS NULL
        THROW 50595, N'Can phien 7 hoac 8 da ket thuc, chua co hoa don.', 1;

    SELECT @TienGio = CAST(ROUND(COALESCE(SUM(d.TienGio),0),0) AS DECIMAL(18,2))
    FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = @MaPhienTest;
    SELECT @TienMon = COALESCE(SUM(gm.ThanhTien),0)
    FROM dbo.DONG_GOI_MON AS gm
    WHERE gm.MaPhien = @MaPhienTest
      AND (gm.TrangThaiPhucVu IS NULL OR gm.TrangThaiPhucVu <> N'Đã hủy');
    SET @Tong = @TienGio + @TienMon;
    IF @Tong <= 100000
        THROW 50596, N'Tong tien phien thu phai tren 100000.', 1;

    INSERT INTO dbo.HOA_DON
      (ThoiDiemLap, TienGioChoi, TienMon, TienGiam, TongPhaiTra,
       DiemCong, TrangThaiThanhToan, MaPhien, MaNVLap, MaKM)
    VALUES
      (DATEADD(MINUTE,5,@KetThuc), @TienGio, @TienMon, 0, @Tong,
       0, N'Chưa thanh toán', @MaPhienTest, 3, NULL);
    SET @MaHDTest = CAST(SCOPE_IDENTITY() AS INT);

    DECLARE @KMHetHan INT;
    SELECT TOP (1) @KMHetHan = MaKM
    FROM dbo.KHUYEN_MAI
    WHERE NgayKetThuc < CAST(DATEADD(MINUTE,5,@KetThuc) AS DATE)
    ORDER BY NgayKetThuc, MaKM;
    IF @KMHetHan IS NULL
        THROW 50593, N'Khong co ma khuyen mai het han trong du lieu mau.', 1;
    UPDATE dbo.HOA_DON SET MaKM = @KMHetHan
    WHERE MaHoaDon = @MaHDTest;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB13-A - Khuyen mai het han' AS CaThu, CAST(NULL AS INT) AS MaLoi,
           N'Lenh sai khong bi chan' AS ThongBao, N'KHONG DAT' AS KetQua;
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER();
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB13-A - Khuyen mai het han' AS CaThu, @MaLoi AS MaLoi,
           @Loi AS ThongBao,
           CASE WHEN @MaLoi = 50531 THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua;
END CATCH;
GO

-- ============================================================================
-- RB13-B - Sua thoi han KM da ap dung
-- Mong doi: loi 50532; tat ca thay doi duoc ROLLBACK.
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @KM INT;
    SELECT TOP (1) @KM = MaKM FROM dbo.HOA_DON
    WHERE MaKM IS NOT NULL ORDER BY MaHoaDon;
    IF @KM IS NULL THROW 50593, N'Khong co hoa don ap dung KM.', 1;
    -- Khoang ngay moi hop le ve thu tu, nhung khong bao phu HD cu.
    UPDATE dbo.KHUYEN_MAI
    SET NgayBatDau = '2024-01-01', NgayKetThuc = '2024-12-31'
    WHERE MaKM = @KM;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB13-B - Sua thoi han KM da ap dung' AS CaThu, CAST(NULL AS INT) AS MaLoi,
           N'Lenh sai khong bi chan' AS ThongBao, N'KHONG DAT' AS KetQua;
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER();
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB13-B - Sua thoi han KM da ap dung' AS CaThu, @MaLoi AS MaLoi,
           @Loi AS ThongBao,
           CASE WHEN @MaLoi = 50532 THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua;
END CATCH;
GO

-- ============================================================================
-- RB13-C - Giam khuyen mai nhung khong co MaKM
-- Mong doi: loi 50535; tat ca thay doi duoc ROLLBACK.
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;
    -- Tao hoa don CHUA thanh toan cho mot phien da ket thuc, chua co hoa don.
    DECLARE @MaPhienTest INT, @MaHDTest INT;
    DECLARE @KetThuc DATETIME2, @TienGio DECIMAL(18,2),
            @TienMon DECIMAL(18,2), @Tong DECIMAL(18,2);
    SELECT TOP (1)
        @MaPhienTest = p.MaPhien,
        @KetThuc = p.GioKetThuc
    FROM dbo.PHIEN_CHOI AS p
    WHERE p.MaPhien IN (7,8)
      AND p.GioKetThuc IS NOT NULL
      AND p.TrangThai = N'Đã kết thúc'
      AND NOT EXISTS (SELECT 1 FROM dbo.HOA_DON AS hd WHERE hd.MaPhien = p.MaPhien)
      AND EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = p.MaPhien)
      AND NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d
                      WHERE d.MaPhien = p.MaPhien AND d.GioKetThucDung IS NULL)
    ORDER BY CASE WHEN p.MaPhien = 7 THEN 0 ELSE 1 END;
    IF @MaPhienTest IS NULL
        THROW 50595, N'Can phien 7 hoac 8 da ket thuc, chua co hoa don.', 1;

    SELECT @TienGio = CAST(ROUND(COALESCE(SUM(d.TienGio),0),0) AS DECIMAL(18,2))
    FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = @MaPhienTest;
    SELECT @TienMon = COALESCE(SUM(gm.ThanhTien),0)
    FROM dbo.DONG_GOI_MON AS gm
    WHERE gm.MaPhien = @MaPhienTest
      AND (gm.TrangThaiPhucVu IS NULL OR gm.TrangThaiPhucVu <> N'Đã hủy');
    SET @Tong = @TienGio + @TienMon;
    IF @Tong <= 100000
        THROW 50596, N'Tong tien phien thu phai tren 100000.', 1;

    INSERT INTO dbo.HOA_DON
      (ThoiDiemLap, TienGioChoi, TienMon, TienGiam, TongPhaiTra,
       DiemCong, TrangThaiThanhToan, MaPhien, MaNVLap, MaKM)
    VALUES
      (DATEADD(MINUTE,5,@KetThuc), @TienGio, @TienMon, 0, @Tong,
       0, N'Chưa thanh toán', @MaPhienTest, 3, NULL);
    SET @MaHDTest = CAST(SCOPE_IDENTITY() AS INT);

    -- Cung thay doi TongPhaiTra de van dung CHECK cua HOA_DON.
    UPDATE dbo.HOA_DON
    SET TienGiamKhuyenMai = 1,
        TienGiam = 1,
        TongPhaiTra = TongPhaiTra - 1
    WHERE MaHoaDon = @MaHDTest;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB13-C - Giam khuyen mai nhung khong co MaKM' AS CaThu, CAST(NULL AS INT) AS MaLoi,
           N'Lenh sai khong bi chan' AS ThongBao, N'KHONG DAT' AS KetQua;
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER();
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB13-C - Giam khuyen mai nhung khong co MaKM' AS CaThu, @MaLoi AS MaLoi,
           @Loi AS ThongBao,
           CASE WHEN @MaLoi = 50535 THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua;
END CATCH;
GO

-- ============================================================================
-- RB13-D - Giam hang khong hop le
-- Mong doi: loi 50533,50534; tat ca thay doi duoc ROLLBACK.
-- Ma loi 50533 (khong phai hoi vien) hoac 50534 (sai phan tram).
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;
    -- Tao hoa don CHUA thanh toan cho mot phien da ket thuc, chua co hoa don.
    DECLARE @MaPhienTest INT, @MaHDTest INT;
    DECLARE @KetThuc DATETIME2, @TienGio DECIMAL(18,2),
            @TienMon DECIMAL(18,2), @Tong DECIMAL(18,2);
    SELECT TOP (1)
        @MaPhienTest = p.MaPhien,
        @KetThuc = p.GioKetThuc
    FROM dbo.PHIEN_CHOI AS p
    WHERE p.MaPhien IN (7,8)
      AND p.GioKetThuc IS NOT NULL
      AND p.TrangThai = N'Đã kết thúc'
      AND NOT EXISTS (SELECT 1 FROM dbo.HOA_DON AS hd WHERE hd.MaPhien = p.MaPhien)
      AND EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = p.MaPhien)
      AND NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d
                      WHERE d.MaPhien = p.MaPhien AND d.GioKetThucDung IS NULL)
    ORDER BY CASE WHEN p.MaPhien = 7 THEN 0 ELSE 1 END;
    IF @MaPhienTest IS NULL
        THROW 50595, N'Can phien 7 hoac 8 da ket thuc, chua co hoa don.', 1;

    SELECT @TienGio = CAST(ROUND(COALESCE(SUM(d.TienGio),0),0) AS DECIMAL(18,2))
    FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = @MaPhienTest;
    SELECT @TienMon = COALESCE(SUM(gm.ThanhTien),0)
    FROM dbo.DONG_GOI_MON AS gm
    WHERE gm.MaPhien = @MaPhienTest
      AND (gm.TrangThaiPhucVu IS NULL OR gm.TrangThaiPhucVu <> N'Đã hủy');
    SET @Tong = @TienGio + @TienMon;
    IF @Tong <= 100000
        THROW 50596, N'Tong tien phien thu phai tren 100000.', 1;

    INSERT INTO dbo.HOA_DON
      (ThoiDiemLap, TienGioChoi, TienMon, TienGiam, TongPhaiTra,
       DiemCong, TrangThaiThanhToan, MaPhien, MaNVLap, MaKM)
    VALUES
      (DATEADD(MINUTE,5,@KetThuc), @TienGio, @TienMon, 0, @Tong,
       0, N'Chưa thanh toán', @MaPhienTest, 3, NULL);
    SET @MaHDTest = CAST(SCOPE_IDENTITY() AS INT);

    UPDATE dbo.HOA_DON
    SET TienGiamTheoHang = 1,
        TienGiam = 1,
        TongPhaiTra = TongPhaiTra - 1
    WHERE MaHoaDon = @MaHDTest;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB13-D - Giam hang khong hop le' AS CaThu, CAST(NULL AS INT) AS MaLoi,
           N'Lenh sai khong bi chan' AS ThongBao, N'KHONG DAT' AS KetQua;
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER();
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB13-D - Giam hang khong hop le' AS CaThu, @MaLoi AS MaLoi,
           @Loi AS ThongBao,
           CASE WHEN @MaLoi = 50533 OR @MaLoi = 50534 THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua;
END CATCH;
GO

-- ============================================================================
-- RB14-A - Thanh toan vuot TongPhaiTra
-- Mong doi: loi 50541; tat ca thay doi duoc ROLLBACK.
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;
    -- Tao hoa don CHUA thanh toan cho mot phien da ket thuc, chua co hoa don.
    DECLARE @MaPhienTest INT, @MaHDTest INT;
    DECLARE @KetThuc DATETIME2, @TienGio DECIMAL(18,2),
            @TienMon DECIMAL(18,2), @Tong DECIMAL(18,2);
    SELECT TOP (1)
        @MaPhienTest = p.MaPhien,
        @KetThuc = p.GioKetThuc
    FROM dbo.PHIEN_CHOI AS p
    WHERE p.MaPhien IN (7,8)
      AND p.GioKetThuc IS NOT NULL
      AND p.TrangThai = N'Đã kết thúc'
      AND NOT EXISTS (SELECT 1 FROM dbo.HOA_DON AS hd WHERE hd.MaPhien = p.MaPhien)
      AND EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = p.MaPhien)
      AND NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d
                      WHERE d.MaPhien = p.MaPhien AND d.GioKetThucDung IS NULL)
    ORDER BY CASE WHEN p.MaPhien = 7 THEN 0 ELSE 1 END;
    IF @MaPhienTest IS NULL
        THROW 50595, N'Can phien 7 hoac 8 da ket thuc, chua co hoa don.', 1;

    SELECT @TienGio = CAST(ROUND(COALESCE(SUM(d.TienGio),0),0) AS DECIMAL(18,2))
    FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = @MaPhienTest;
    SELECT @TienMon = COALESCE(SUM(gm.ThanhTien),0)
    FROM dbo.DONG_GOI_MON AS gm
    WHERE gm.MaPhien = @MaPhienTest
      AND (gm.TrangThaiPhucVu IS NULL OR gm.TrangThaiPhucVu <> N'Đã hủy');
    SET @Tong = @TienGio + @TienMon;
    IF @Tong <= 100000
        THROW 50596, N'Tong tien phien thu phai tren 100000.', 1;

    INSERT INTO dbo.HOA_DON
      (ThoiDiemLap, TienGioChoi, TienMon, TienGiam, TongPhaiTra,
       DiemCong, TrangThaiThanhToan, MaPhien, MaNVLap, MaKM)
    VALUES
      (DATEADD(MINUTE,5,@KetThuc), @TienGio, @TienMon, 0, @Tong,
       0, N'Chưa thanh toán', @MaPhienTest, 3, NULL);
    SET @MaHDTest = CAST(SCOPE_IDENTITY() AS INT);

    INSERT INTO dbo.GIAO_DICH_THANH_TOAN
      (ThoiDiemThanhToan, SoTien, PhuongThuc, MaThamChieu,
       TrangThai, MaHoaDon, MaNVXacNhan)
    VALUES (DATEADD(MINUTE,10,@KetThuc), @Tong + 10000,
            N'Tiền mặt',NULL,N'Thành công',@MaHDTest,3);
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB14-A - Thanh toan vuot TongPhaiTra' AS CaThu, CAST(NULL AS INT) AS MaLoi,
           N'Lenh sai khong bi chan' AS ThongBao, N'KHONG DAT' AS KetQua;
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER();
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB14-A - Thanh toan vuot TongPhaiTra' AS CaThu, @MaLoi AS MaLoi,
           @Loi AS ThongBao,
           CASE WHEN @MaLoi = 50541 THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua;
END CATCH;
GO

-- ============================================================================
-- RB14-B | THANH TOAN MOT PHAN, SAU DO THANH TOAN DU
-- Mong doi: hoa don chuyen mot phan -> da thanh toan;
--           phien chuyen da ket thuc -> da thanh toan.
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;
    -- Tao hoa don CHUA thanh toan cho mot phien da ket thuc, chua co hoa don.
    DECLARE @MaPhienTest INT, @MaHDTest INT;
    DECLARE @KetThuc DATETIME2, @TienGio DECIMAL(18,2),
            @TienMon DECIMAL(18,2), @Tong DECIMAL(18,2);
    SELECT TOP (1)
        @MaPhienTest = p.MaPhien,
        @KetThuc = p.GioKetThuc
    FROM dbo.PHIEN_CHOI AS p
    WHERE p.MaPhien IN (7,8)
      AND p.GioKetThuc IS NOT NULL
      AND p.TrangThai = N'Đã kết thúc'
      AND NOT EXISTS (SELECT 1 FROM dbo.HOA_DON AS hd WHERE hd.MaPhien = p.MaPhien)
      AND EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = p.MaPhien)
      AND NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d
                      WHERE d.MaPhien = p.MaPhien AND d.GioKetThucDung IS NULL)
    ORDER BY CASE WHEN p.MaPhien = 7 THEN 0 ELSE 1 END;
    IF @MaPhienTest IS NULL
        THROW 50595, N'Can phien 7 hoac 8 da ket thuc, chua co hoa don.', 1;

    SELECT @TienGio = CAST(ROUND(COALESCE(SUM(d.TienGio),0),0) AS DECIMAL(18,2))
    FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = @MaPhienTest;
    SELECT @TienMon = COALESCE(SUM(gm.ThanhTien),0)
    FROM dbo.DONG_GOI_MON AS gm
    WHERE gm.MaPhien = @MaPhienTest
      AND (gm.TrangThaiPhucVu IS NULL OR gm.TrangThaiPhucVu <> N'Đã hủy');
    SET @Tong = @TienGio + @TienMon;
    IF @Tong <= 100000
        THROW 50596, N'Tong tien phien thu phai tren 100000.', 1;

    INSERT INTO dbo.HOA_DON
      (ThoiDiemLap, TienGioChoi, TienMon, TienGiam, TongPhaiTra,
       DiemCong, TrangThaiThanhToan, MaPhien, MaNVLap, MaKM)
    VALUES
      (DATEADD(MINUTE,5,@KetThuc), @TienGio, @TienMon, 0, @Tong,
       0, N'Chưa thanh toán', @MaPhienTest, 3, NULL);
    SET @MaHDTest = CAST(SCOPE_IDENTITY() AS INT);

    INSERT INTO dbo.GIAO_DICH_THANH_TOAN
      (ThoiDiemThanhToan,SoTien,PhuongThuc,MaThamChieu,
       TrangThai,MaHoaDon,MaNVXacNhan)
    VALUES (DATEADD(MINUTE,10,@KetThuc),100000,N'Tiền mặt',NULL,
            N'Thành công',@MaHDTest,3);

    DECLARE @MotPhan BIT = 0, @Du BIT = 0;
    IF EXISTS (
      SELECT 1 FROM dbo.HOA_DON AS hd
      JOIN dbo.PHIEN_CHOI AS p ON p.MaPhien = hd.MaPhien
      WHERE hd.MaHoaDon = @MaHDTest
        AND hd.TrangThaiThanhToan = N'Thanh toán một phần'
        AND p.TrangThai = N'Đã kết thúc'
    ) SET @MotPhan = 1;

    INSERT INTO dbo.GIAO_DICH_THANH_TOAN
      (ThoiDiemThanhToan,SoTien,PhuongThuc,MaThamChieu,
       TrangThai,MaHoaDon,MaNVXacNhan)
    VALUES (DATEADD(MINUTE,15,@KetThuc),@Tong-100000,N'Tiền mặt',NULL,
            N'Thành công',@MaHDTest,3);

    IF EXISTS (
      SELECT 1 FROM dbo.HOA_DON AS hd
      JOIN dbo.PHIEN_CHOI AS p ON p.MaPhien = hd.MaPhien
      WHERE hd.MaHoaDon = @MaHDTest
        AND hd.TrangThaiThanhToan = N'Đã thanh toán'
        AND p.TrangThai = N'Đã thanh toán'
    ) SET @Du = 1;

    SELECT N'RB14-B - Thanh toan mot phan / du' AS CaThu,
           @Tong AS TongPhaiTra,
           @MotPhan AS DungTrangThaiMotPhan,
           @Du AS DungTrangThaiDaThanhToan,
           CASE WHEN @MotPhan=1 AND @Du=1 THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB14-B - Thanh toan mot phan / du' AS CaThu,
           ERROR_NUMBER() AS MaLoi, @Loi AS ThongBao, N'CAN KIEM TRA' AS KetQua;
END CATCH;
GO

-- ============================================================================
-- RB14-C - Sua GD cua hoa don da thanh toan
-- Mong doi: loi 50542; tat ca thay doi duoc ROLLBACK.
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;

    UPDATE TOP(1) dbo.GIAO_DICH_THANH_TOAN
    SET SoTien = SoTien + 1
    WHERE MaHoaDon IN (
       SELECT MaHoaDon FROM dbo.HOA_DON
       WHERE TrangThaiThanhToan = N'Đã thanh toán'
    ) AND TrangThai = N'Thành công';
    IF @@ROWCOUNT = 0 THROW 50592, N'Khong tim thay GD thanh cong cua HD da thanh toan.',1;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB14-C - Sua GD cua hoa don da thanh toan' AS CaThu, CAST(NULL AS INT) AS MaLoi,
           N'Lenh sai khong bi chan' AS ThongBao, N'KHONG DAT' AS KetQua;
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER();
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB14-C - Sua GD cua hoa don da thanh toan' AS CaThu, @MaLoi AS MaLoi,
           @Loi AS ThongBao,
           CASE WHEN @MaLoi = 50542 THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua;
END CATCH;
GO

-- ============================================================================
-- RB14-D - Sua HD da thanh toan
-- Mong doi: loi 50543; tat ca thay doi duoc ROLLBACK.
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;

    -- Doi thoi diem lap nho, khong doi cong thuc tien va ma khuyen mai.
    UPDATE dbo.HOA_DON
    SET ThoiDiemLap = DATEADD(SECOND, 1, ThoiDiemLap)
    WHERE MaHoaDon = 1;
    IF @@ROWCOUNT = 0 THROW 50592, N'Khong co hoa don 1.',1;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB14-D - Sua HD da thanh toan' AS CaThu, CAST(NULL AS INT) AS MaLoi,
           N'Lenh sai khong bi chan' AS ThongBao, N'KHONG DAT' AS KetQua;
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER();
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB14-D - Sua HD da thanh toan' AS CaThu, @MaLoi AS MaLoi,
           @Loi AS ThongBao,
           CASE WHEN @MaLoi = 50543 THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua;
END CATCH;
GO

-- ============================================================================
-- RB14-E - Xoa doan gio cua phien da thanh toan
-- Mong doi: loi 50545, hoac 50486/50487 neu trigger RB8 cua Dung (doan phai phu kin phien da ket thuc)
-- chay truoc; tat ca thay doi duoc ROLLBACK.
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;

    DELETE TOP (1) FROM dbo.DOAN_SU_DUNG_BAN WHERE MaPhien = 1;
    IF @@ROWCOUNT = 0 THROW 50592, N'Phien 1 khong co doan su dung ban.',1;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB14-E - Xoa doan gio cua phien da thanh toan' AS CaThu, CAST(NULL AS INT) AS MaLoi,
           N'Lenh sai khong bi chan' AS ThongBao, N'KHONG DAT' AS KetQua;
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER();
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB14-E - Xoa doan gio cua phien da thanh toan' AS CaThu, @MaLoi AS MaLoi,
           @Loi AS ThongBao,
           CASE WHEN @MaLoi IN (50545, 50486, 50487) THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua;
END CATCH;
GO

-- ============================================================================
-- RB14-F - Xoa dong mon cua phien da thanh toan
-- Mong doi: loi 50546, hoac 50405 neu trigger RB10 cua Dung (khong duoc xoa dong goi mon) chay truoc;
-- tat ca thay doi duoc ROLLBACK.
-- ============================================================================
BEGIN TRY
    BEGIN TRANSACTION;

    DELETE TOP (1) FROM dbo.DONG_GOI_MON WHERE MaPhien = 1;
    IF @@ROWCOUNT = 0 THROW 50592, N'Phien 1 khong co dong goi mon.',1;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB14-F - Xoa dong mon cua phien da thanh toan' AS CaThu, CAST(NULL AS INT) AS MaLoi,
           N'Lenh sai khong bi chan' AS ThongBao, N'KHONG DAT' AS KetQua;
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER();
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB14-F - Xoa dong mon cua phien da thanh toan' AS CaThu, @MaLoi AS MaLoi,
           @Loi AS ThongBao,
           CASE WHEN @MaLoi IN (50546, 50405) THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua;
END CATCH;
GO

-- ============================================================================
-- RB14-G - Sua trang thai phien da thanh toan
-- Mong doi: loi 50547; tat ca thay doi duoc ROLLBACK.  
-- ===========================================================================
BEGIN TRY
    BEGIN TRANSACTION;

    UPDATE dbo.PHIEN_CHOI SET TrangThai = N'Đã kết thúc' WHERE MaPhien = 1;
    IF @@ROWCOUNT = 0 THROW 50592, N'Khong co phien 1.',1;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB14-G - Sua trang thai phien da thanh toan' AS CaThu, CAST(NULL AS INT) AS MaLoi,
           N'Lenh sai khong bi chan' AS ThongBao, N'KHONG DAT' AS KetQua;
END TRY
BEGIN CATCH
    DECLARE @MaLoi INT = ERROR_NUMBER();
    DECLARE @Loi NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT N'RB14-G - Sua trang thai phien da thanh toan' AS CaThu, @MaLoi AS MaLoi,
           @Loi AS ThongBao,
           CASE WHEN @MaLoi = 50547 THEN N'DAT' ELSE N'CAN KIEM TRA' END AS KetQua;
END CATCH;
GO

-- ============================================================================
-- PROC-A | THONG KE DOANH THU: DU LIEU MAU THANG 10/2025
-- Demo co SUM, GROUP BY, HAVING, WHERE, ORDER BY tren 3 bang.
-- ============================================================================
EXEC dbo.sp_ThongKeDoanhThu
    @TuNgay = '2025-10-01',
    @DenNgay = '2025-10-31',
    @DoanhThuToiThieu = 0;
GO

-- PROC-B | NHOM NGAY CO DOANH THU >= 500000
EXEC dbo.sp_ThongKeDoanhThu
    @TuNgay = '2025-10-01',
    @DenNgay = '2025-10-31',
    @DoanhThuToiThieu = 500000;
GO

-- PROC-C | NGAY KHONG HOP LE, MONG DOI 50571
BEGIN TRY
    EXEC dbo.sp_ThongKeDoanhThu
        @TuNgay = '2025-10-31',
        @DenNgay = '2025-10-01',
        @DoanhThuToiThieu = 0;
    SELECT N'PROC-C - Ngay sai' AS CaThu, N'KHONG DAT' AS KetQua;
END TRY
BEGIN CATCH
    SELECT N'PROC-C - Ngay sai' AS CaThu,
           ERROR_NUMBER() AS MaLoi, ERROR_MESSAGE() AS ThongBao,
           CASE WHEN ERROR_NUMBER() = 50571 THEN N'DAT'
                ELSE N'CAN KIEM TRA' END AS KetQua;
END CATCH;
GO

-- ============================================================================
-- KIEM TRA DU LIEU KHONG BI THAY DOI SAU DEMO
-- Vi moi test DML deu ROLLBACK, so lieu mau se duoc giu nguyen.
-- ============================================================================
SELECT hd.MaHoaDon, hd.MaPhien, hd.TongPhaiTra, hd.TrangThaiThanhToan,
       pc.TrangThai AS TrangThaiPhien
FROM dbo.HOA_DON AS hd
JOIN dbo.PHIEN_CHOI AS pc ON pc.MaPhien = hd.MaPhien
WHERE hd.MaHoaDon IN (1,2,3,4,5)
ORDER BY hd.MaHoaDon;
GO



-- ############################################################################
-- PHẦN 5. RB15, MỤC 2.1, sp_TraCuuKhachHang VÀ HÀM THÊM · Người viết: Đào Huy Phong
-- Bảng tổng hợp #KetQuaPhong ở cuối phần.
-- ############################################################################

PRINT N'';
PRINT N'############ PHẦN 5. RB15, MỤC 2.1, sp_TraCuuKhachHang VÀ HÀM THÊM · Người viết: Đào Huy Phong ############';
GO

SET NOCOUNT ON;
GO

IF OBJECT_ID(N'tempdb..#KetQuaPhong') IS NOT NULL DROP TABLE #KetQuaPhong;
CREATE TABLE #KetQuaPhong
(
    STT      INT IDENTITY(1,1) PRIMARY KEY,
    CaThu    NVARCHAR(160) NOT NULL,
    MaLoi    INT           NULL,
    ThongBao NVARCHAR(4000) NULL,
    KetQua   NVARCHAR(20)  NOT NULL
);
GO

PRINT N'====================================================================';
PRINT N'              KỊCH BẢN DEMO PHẦN VIỆC - ĐÀO HUY PHONG              ';
PRINT N'====================================================================';
GO

-- ============================================================================
-- PHẦN 1: KIỂM THỬ RÀNG BUỘC NGỮ NGHĨA RB15 (ĐIỂM TÍCH LŨY & HẠNG THÀNH VIÊN)
-- ============================================================================
PRINT N'';
PRINT N'===== PHẦN 1: KIỂM THỬ TRIGGER RB15 =====';
GO

-- 1.1. Trigger trg_HOI_VIEN_RB15_CapNhatHang: đổi điểm tích lũy -> tự nâng hạng (ROLLBACK)
BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @HangTruoc INT, @HangSau INT;
    SELECT @HangTruoc = MaHang FROM dbo.HOI_VIEN WHERE MaKH = 3; -- Đang 50 điểm, hạng 1 (Đồng)

    UPDATE dbo.HOI_VIEN SET DiemTichLuy = 350 WHERE MaKH = 3;    -- Mốc >= 300 là hạng 3 (Vàng)

    SELECT @HangSau = MaHang FROM dbo.HOI_VIEN WHERE MaKH = 3;

    SELECT hv.MaKH,
           CONCAT_WS(N' ', kh.Ho, kh.TenDem, kh.Ten) AS HoTen,
           @HangTruoc AS MaHangTruoc,
           hv.DiemTichLuy AS DiemMoi,
           hv.MaHang AS MaHangMoi,
           h.TenHang AS TenHangMoi
    FROM dbo.HOI_VIEN AS hv
    JOIN dbo.KHACH_HANG AS kh     ON kh.MaKH = hv.MaKH
    JOIN dbo.HANG_THANH_VIEN AS h ON h.MaHang = hv.MaHang
    WHERE hv.MaKH = 3;

    ROLLBACK TRANSACTION;

    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.1. Tự động nâng hạng hội viên MaKH=3 (Đồng -> Vàng)', NULL,
            CONCAT(N'MaHang đổi từ ', @HangTruoc, N' sang ', @HangSau, N' rồi ROLLBACK'),
            CASE WHEN @HangTruoc = 1 AND @HangSau = 3 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END TRY
BEGIN CATCH
    DECLARE @Ma11 INT = ERROR_NUMBER(), @Loi11 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.1. Tự động nâng hạng hội viên MaKH=3', @Ma11, @Loi11, N'CẦN KIỂM TRA');
END CATCH;
GO

-- 1.2. Chặn điểm tích lũy âm bởi CHECK CK_HoiVien_DiemTichLuy. Mong đợi: lỗi 547
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.HOI_VIEN SET DiemTichLuy = -50 WHERE MaKH = 3;
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.2. Chặn cập nhật điểm tích lũy âm (CK_HoiVien_DiemTichLuy)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma12 INT = ERROR_NUMBER(), @Loi12 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.2. Chặn cập nhật điểm tích lũy âm (CK_HoiVien_DiemTichLuy)', @Ma12, @Loi12,
            CASE WHEN @Ma12 = 547 AND @Loi12 LIKE N'%CK_HoiVien_DiemTichLuy%' THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 1.3. Chặn xóa hạng thành viên đang có hội viên (INSTEAD OF DELETE). Mong đợi: lỗi 50219
BEGIN TRY
    BEGIN TRANSACTION;
    DELETE FROM dbo.HANG_THANH_VIEN WHERE MaHang = 1; -- Hạng Đồng đang có MaKH 3, 6
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.3. Chặn xóa hạng thành viên đang có hội viên (50219)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma13 INT = ERROR_NUMBER(), @Loi13 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.3. Chặn xóa hạng thành viên đang có hội viên (50219)', @Ma13, @Loi13,
            CASE WHEN @Ma13 = 50219 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 1.4. Thanh toán hóa đơn thật của phiên 7 (hội viên MaKH=4):
--      Lấy đúng TienGioChoi từ DOAN_SU_DUNG_BAN và TienMon từ DONG_GOI_MON (thỏa RB12),
--      lập hóa đơn 'Chưa thanh toán', sau đó thêm GIAO_DICH_THANH_TOAN đủ tiền (RB14) ->
--      trigger RB15 tự ghi DiemCong = FLOOR(TongPhaiTra / 10000) và cộng vào HOI_VIEN.DiemTichLuy.
BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @DiemTruoc INT, @DiemSau INT, @DiemCongHD INT, @TrangThaiHD NVARCHAR(30);
    DECLARE @TienGio DECIMAL(18,2), @TienMon DECIMAL(18,2), @GiamHang DECIMAL(18,2), @TongPhaiTra DECIMAL(18,2);
    DECLARE @PhanTramHang DECIMAL(5,2), @MaHDMoi INT, @DiemKyVong INT;

    SELECT @DiemTruoc = hv.DiemTichLuy, @PhanTramHang = h.PhanTramGiamGia
    FROM dbo.HOI_VIEN AS hv
    JOIN dbo.HANG_THANH_VIEN AS h ON h.MaHang = hv.MaHang
    WHERE hv.MaKH = 4;

    SELECT @TienGio = CAST(ROUND(COALESCE(SUM(d.TienGio), 0), 0) AS DECIMAL(18,2))
    FROM dbo.DOAN_SU_DUNG_BAN AS d
    WHERE d.MaPhien = 7;

    SELECT @TienMon = COALESCE(SUM(gm.ThanhTien), 0)
    FROM dbo.DONG_GOI_MON AS gm
    WHERE gm.MaPhien = 7 AND gm.TrangThaiPhucVu <> N'Đã hủy';

    -- Áp dụng giảm theo hạng Bạch Kim (15% trên tiền giờ) đúng quy tắc RB13
    SET @GiamHang = CAST(ROUND(@TienGio * @PhanTramHang / 100.0, 0) AS DECIMAL(18,2));
    SET @TongPhaiTra = @TienGio + @TienMon - @GiamHang;
    SET @DiemKyVong = FLOOR(@TongPhaiTra / 10000.0);

    INSERT INTO dbo.HOA_DON
        (ThoiDiemLap, TienGioChoi, TienMon, TienGiam, TienGiamTheoHang, TienGiamKhuyenMai,
         TongPhaiTra, DiemCong, TrangThaiThanhToan, MaPhien, MaNVLap, MaKM)
    VALUES
        ('2025-10-24 22:35:00', @TienGio, @TienMon, @GiamHang, @GiamHang, 0,
         @TongPhaiTra, 0, N'Chưa thanh toán', 7, 3, NULL);

    SET @MaHDMoi = SCOPE_IDENTITY();

    INSERT INTO dbo.GIAO_DICH_THANH_TOAN
        (ThoiDiemThanhToan, SoTien, PhuongThuc, MaThamChieu, TrangThai, MaHoaDon, MaNVXacNhan)
    VALUES
        ('2025-10-24 22:36:00', @TongPhaiTra, N'Tiền mặt', NULL, N'Thành công', @MaHDMoi, 3);

    SELECT @DiemCongHD = DiemCong, @TrangThaiHD = TrangThaiThanhToan
    FROM dbo.HOA_DON WHERE MaHoaDon = @MaHDMoi;

    SELECT @DiemSau = DiemTichLuy FROM dbo.HOI_VIEN WHERE MaKH = 4;

    SELECT @MaHDMoi AS MaHoaDon, 7 AS MaPhien, @TienGio AS TienGioChoi, @TienMon AS TienMon,
           @GiamHang AS TienGiamTheoHang, @TongPhaiTra AS TongPhaiTra,
           @TrangThaiHD AS TrangThaiSauGD, @DiemCongHD AS DiemCongTuTinh,
           @DiemTruoc AS DiemHoiVienTruoc, @DiemSau AS DiemHoiVienSau;

    ROLLBACK TRANSACTION;

    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.4. Thanh toán hóa đơn phiên 7 -> tự ghi DiemCong & cộng điểm', NULL,
            CONCAT(N'TongPhaiTra=', @TongPhaiTra, N', DiemCong=', @DiemCongHD, N', DiemTichLuy: ', @DiemTruoc, N' -> ', @DiemSau),
            CASE WHEN @TrangThaiHD = N'Đã thanh toán'
                      AND @DiemCongHD = @DiemKyVong
                      AND @DiemSau = @DiemTruoc + @DiemKyVong
                 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END TRY
BEGIN CATCH
    DECLARE @Ma14 INT = ERROR_NUMBER(), @Loi14 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.4. Thanh toán hóa đơn phiên 7 -> tự ghi DiemCong & cộng điểm', @Ma14, @Loi14, N'CẦN KIỂM TRA');
END CATCH;
GO

-- 1.5. Chặn cộng điểm cho hóa đơn khách không phải hội viên (phiên 5 là khách vãng lai). Mong đợi: lỗi 50216
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.HOA_DON SET DiemCong = 3 WHERE MaPhien = 5;
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.5. Chặn cộng điểm hóa đơn khách vãng lai (50216)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma15 INT = ERROR_NUMBER(), @Loi15 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.5. Chặn cộng điểm hóa đơn khách vãng lai (50216)', @Ma15, @Loi15,
            CASE WHEN @Ma15 = 50216 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 1.6. Chặn sửa điểm cộng của hóa đơn hội viên đã thanh toán (phiên 2 của hội viên MaKH=1). Mong đợi: lỗi 50217
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.HOA_DON SET DiemCong = 999 WHERE MaPhien = 2;
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.6. Chặn sửa điểm cộng của hóa đơn đã thanh toán (50217)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma16 INT = ERROR_NUMBER(), @Loi16 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.6. Chặn sửa điểm cộng của hóa đơn đã thanh toán (50217)', @Ma16, @Loi16,
            CASE WHEN @Ma16 = 50217 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 1.7. Đổi mốc điểm tối thiểu của hạng Đồng lên 60 làm MaKH=6 (39 điểm) không còn hạng phù hợp. Mong đợi: lỗi 50218
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.HANG_THANH_VIEN SET DiemToiThieu = 60 WHERE MaHang = 1;
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.7. Chặn đổi mốc điểm làm hội viên mất hạng phù hợp (50218)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma17 INT = ERROR_NUMBER(), @Loi17 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'1.7. Chặn đổi mốc điểm làm hội viên mất hạng phù hợp (50218)', @Ma17, @Loi17,
            CASE WHEN @Ma17 = 50218 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- ============================================================================
-- PHẦN 2: KIỂM THỬ THỦ TỤC THÊM, SỬA, XÓA KHACH_HANG (MỤC 2.1)
-- ============================================================================
PRINT N'';
PRINT N'===== PHẦN 2: KIỂM THỬ THỦ TỤC THÊM, SỬA, XÓA KHACH_HANG =====';
GO

-- 2.1. Thêm khách hàng hợp lệ (tự sinh MaKH IDENTITY) rồi ROLLBACK
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @NewMaKH INT;
    EXEC dbo.sp_ThemKhachHang
        @Ho = N'Lý',
        @TenDem = N'Hải',
        @Ten = N'Nam',
        @NgaySinh = '1997-05-15',
        @GioiTinh = N'Nam',
        @SoDienThoai = '0919998877',
        @MaKH = @NewMaKH OUTPUT;

    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.1. sp_ThemKhachHang hợp lệ (sinh MaKH tự động)', NULL,
            CONCAT(N'Sinh MaKH=', @NewMaKH, N' thành công rồi ROLLBACK'),
            CASE WHEN @NewMaKH IS NOT NULL THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END TRY
BEGIN CATCH
    DECLARE @Ma21 INT = ERROR_NUMBER(), @Loi21 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.1. sp_ThemKhachHang hợp lệ', @Ma21, @Loi21, N'CẦN KIỂM TRA');
END CATCH;
GO

-- 2.2. Thêm thất bại: Họ để trống. Mong đợi: lỗi 50202
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_ThemKhachHang @Ho = N'   ', @TenDem = N'Văn', @Ten = N'Bình';
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.2. sp_ThemKhachHang: Họ để trống (50202)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma22 INT = ERROR_NUMBER(), @Loi22 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.2. sp_ThemKhachHang: Họ để trống (50202)', @Ma22, @Loi22,
            CASE WHEN @Ma22 = 50202 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 2.3. Thêm thất bại: Tên để trống. Mong đợi: lỗi 50203
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_ThemKhachHang @Ho = N'Trịnh', @TenDem = NULL, @Ten = N'';
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.3. sp_ThemKhachHang: Tên để trống (50203)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma23 INT = ERROR_NUMBER(), @Loi23 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.3. sp_ThemKhachHang: Tên để trống (50203)', @Ma23, @Loi23,
            CASE WHEN @Ma23 = 50203 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 2.4. Thêm thất bại: Giới tính sai. Mong đợi: lỗi 50204
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_ThemKhachHang @Ho = N'Phan', @Ten = N'Thảo', @GioiTinh = N'KhôngRõ';
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.4. sp_ThemKhachHang: Giới tính không hợp lệ (50204)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma24 INT = ERROR_NUMBER(), @Loi24 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.4. sp_ThemKhachHang: Giới tính không hợp lệ (50204)', @Ma24, @Loi24,
            CASE WHEN @Ma24 = 50204 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 2.5. Thêm thất bại: Ngày sinh ở tương lai. Mong đợi: lỗi 50205
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_ThemKhachHang @Ho = N'Đoàn', @Ten = N'Khánh', @NgaySinh = '2099-01-01';
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.5. sp_ThemKhachHang: Ngày sinh ở tương lai (50205)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma25 INT = ERROR_NUMBER(), @Loi25 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.5. sp_ThemKhachHang: Ngày sinh ở tương lai (50205)', @Ma25, @Loi25,
            CASE WHEN @Ma25 = 50205 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 2.6. Thêm thất bại: Sai định dạng SĐT. Mong đợi: lỗi 50207
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_ThemKhachHang @Ho = N'Lê', @Ten = N'Toàn', @SoDienThoai = '12345ABC';
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.6. sp_ThemKhachHang: Sai định dạng SĐT (50207)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma26 INT = ERROR_NUMBER(), @Loi26 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.6. sp_ThemKhachHang: Sai định dạng SĐT (50207)', @Ma26, @Loi26,
            CASE WHEN @Ma26 = 50207 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 2.7. Thêm thất bại: Trùng SĐT của khách khác (0903123456 của MaKH=1). Mong đợi: lỗi 50208
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_ThemKhachHang @Ho = N'Lê', @Ten = N'Toàn', @SoDienThoai = '0903123456';
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.7. sp_ThemKhachHang: Trùng SĐT khách khác (50208)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma27 INT = ERROR_NUMBER(), @Loi27 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.7. sp_ThemKhachHang: Trùng SĐT khách khác (50208)', @Ma27, @Loi27,
            CASE WHEN @Ma27 = 50208 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 2.8. Sửa khách hàng hợp lệ rồi ROLLBACK
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_SuaKhachHang
        @MaKH = 1,
        @Ho = N'Trần',
        @TenDem = N'Văn',
        @Ten = N'Bình Minh',
        @NgaySinh = '1992-06-15',
        @GioiTinh = N'Nam',
        @SoDienThoai = '0903123456';
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.8. sp_SuaKhachHang hợp lệ trên MaKH=1', NULL, N'Cập nhật thành công rồi ROLLBACK', N'ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma28 INT = ERROR_NUMBER(), @Loi28 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.8. sp_SuaKhachHang hợp lệ', @Ma28, @Loi28, N'CẦN KIỂM TRA');
END CATCH;
GO

-- 2.9. Sửa thất bại: Mã khách hàng không tồn tại. Mong đợi: lỗi 50209
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_SuaKhachHang @MaKH = 9999, @Ho = N'Không', @Ten = N'Tồn Tại';
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.9. sp_SuaKhachHang: Mã khách không tồn tại (50209)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma29 INT = ERROR_NUMBER(), @Loi29 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.9. sp_SuaKhachHang: Mã khách không tồn tại (50209)', @Ma29, @Loi29,
            CASE WHEN @Ma29 = 50209 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 2.10a. Chặn xóa khách hàng đã có phiếu đặt bàn (MaKH=1 có MaDatBan=1). Mong đợi: lỗi 50210
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_XoaKhachHang @MaKH = 1;
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.10a. sp_XoaKhachHang: Chặn khách đã có phiếu đặt bàn (50210)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma210a INT = ERROR_NUMBER(), @Loi210a NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.10a. sp_XoaKhachHang: Chặn khách đã có phiếu đặt bàn (50210)', @Ma210a, @Loi210a,
            CASE WHEN @Ma210a = 50210 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 2.10b. Chặn xóa khách hàng chưa đặt bàn nhưng đã mở phiên chơi (MaKH=10 mở phiên mới). Mong đợi: lỗi 50211
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.PHIEN_CHOI (GioBatDau, TrangThai, MaNVMoPhien, MaKH)
    VALUES ('2025-10-25 16:00:00', N'Đang chơi', 3, 10);

    EXEC dbo.sp_XoaKhachHang @MaKH = 10;
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.10b. sp_XoaKhachHang: Chặn khách đã có phiên chơi (50211)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma210b INT = ERROR_NUMBER(), @Loi210b NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.10b. sp_XoaKhachHang: Chặn khách đã có phiên chơi (50211)', @Ma210b, @Loi210b,
            CASE WHEN @Ma210b = 50211 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 2.10c. Chặn xóa hội viên đang có điểm tích lũy > 0 (MaKH=10 chưa có đặt bàn/phiên chơi, đăng ký hội viên 50 điểm). Mong đợi: lỗi 50212
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.HOI_VIEN (MaKH, DiemTichLuy, MaHang, MaTK)
    VALUES (10, 50, 1, NULL);

    EXEC dbo.sp_XoaKhachHang @MaKH = 10;
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.10c. sp_XoaKhachHang: Chặn xóa hội viên đang có điểm (50212)', NULL, N'Lệnh sai không bị chặn', N'KHÔNG ĐẠT');
END TRY
BEGIN CATCH
    DECLARE @Ma210c INT = ERROR_NUMBER(), @Loi210c NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.10c. sp_XoaKhachHang: Chặn xóa hội viên đang có điểm (50212)', @Ma210c, @Loi210c,
            CASE WHEN @Ma210c = 50212 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END CATCH;
GO

-- 2.11. Xóa hợp lệ khách hàng chưa phát sinh đặt bàn/phiên chơi (MaKH=10) rồi ROLLBACK
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.sp_XoaKhachHang @MaKH = 10;
    DECLARE @ConTonTai INT = CASE WHEN EXISTS (SELECT 1 FROM dbo.KHACH_HANG WHERE MaKH = 10) THEN 1 ELSE 0 END;
    ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.11. sp_XoaKhachHang hợp lệ (MaKH=10 chưa có giao dịch)', NULL,
            N'Xóa thành công trong giao tác rồi ROLLBACK',
            CASE WHEN @ConTonTai = 0 THEN N'ĐẠT' ELSE N'CẦN KIỂM TRA' END);
END TRY
BEGIN CATCH
    DECLARE @Ma211 INT = ERROR_NUMBER(), @Loi211 NVARCHAR(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #KetQuaPhong (CaThu, MaLoi, ThongBao, KetQua)
    VALUES (N'2.11. sp_XoaKhachHang hợp lệ (MaKH=10)', @Ma211, @Loi211, N'CẦN KIỂM TRA');
END CATCH;
GO

-- ============================================================================
-- PHẦN 3: KIỂM THỬ THỦ TỤC TRA CỨU & THỐNG KÊ (MỤC 2.3)
-- ============================================================================
PRINT N'';
PRINT N'===== PHẦN 3: KIỂM THỬ THỦ TỤC TRA CỨU & THỐNG KÊ =====';
GO

-- 3.1. Tra cứu tất cả khách hàng, sắp xếp theo điểm tích lũy giảm dần
EXEC dbo.sp_TraCuuKhachHang @SapXepTheo = 'DiemTichLuy', @HuongSapXep = 'DESC';
GO

-- 3.2. Tra cứu lọc Hội viên hạng Vàng (MaHang = 3)
EXEC dbo.sp_TraCuuKhachHang @LoaiKhach = 'HoiVien', @MaHang = 3;
GO

-- 3.3. Thống kê khách hàng có tổng chi tiêu >= 200.000 VNĐ (GROUP BY + HAVING)
EXEC dbo.sp_ThongKeChiTieuKhachHang @SoLuotChoiToiThieu = 1, @TongChiTieuToiThieu = 200000;
GO

-- ============================================================================
-- PHẦN 4: KIỂM THỬ HÀM TÍNH TOÁN UDF CÓ CON TRỎ CURSOR (MỤC 2.4)
-- ============================================================================
PRINT N'';
PRINT N'===== PHẦN 4: KIỂM THỬ HÀM UDF DÙNG CURSOR =====';
GO

-- 4.1. Hàm fn_XacDinhHangThanhVien
SELECT
    dbo.fn_XacDinhHangThanhVien(0)    AS Hang_0Diem_Mong1,
    dbo.fn_XacDinhHangThanhVien(150)  AS Hang_150Diem_Mong2,
    dbo.fn_XacDinhHangThanhVien(350)  AS Hang_350Diem_Mong3,
    dbo.fn_XacDinhHangThanhVien(750)  AS Hang_750Diem_Mong4,
    dbo.fn_XacDinhHangThanhVien(1250) AS Hang_1250Diem_Mong5,
    dbo.fn_XacDinhHangThanhVien(-10)  AS Hang_Am_MongNULL;
GO

-- 4.2. Hàm fn_TinhTongChiTieuKhachHang
SELECT
    kh.MaKH,
    CONCAT_WS(N' ', kh.Ho, kh.TenDem, kh.Ten) AS HoTen,
    dbo.fn_TinhTongChiTieuKhachHang(kh.MaKH) AS TongChiTieuDaThanhToan
FROM dbo.KHACH_HANG AS kh
ORDER BY kh.MaKH;
GO

-- ============================================================================
-- BẢNG TỔNG HỢP KẾT QUẢ KIỂM THỬ & ĐỐI CHIẾU DỮ LIỆU MẪU KHÔNG BỊ LỆCH
-- ============================================================================
PRINT N'';
PRINT N'===== TỔNG HỢP KẾT QUẢ DEMO PHONG =====';
SELECT STT, CaThu, MaLoi, KetQua, ThongBao FROM #KetQuaPhong ORDER BY STT;

SELECT
    (SELECT COUNT(*) FROM #KetQuaPhong) AS TongSoCa,
    (SELECT COUNT(*) FROM #KetQuaPhong WHERE KetQua = N'ĐẠT') AS SoCaDat,
    (SELECT COUNT(*) FROM dbo.KHACH_HANG) AS SoKhachHangMau_Mong10,
    (SELECT DiemTichLuy FROM dbo.HOI_VIEN WHERE MaKH = 3) AS DiemMaKH3_Mong50,
    (SELECT COUNT(*) FROM dbo.HOA_DON WHERE MaPhien = 7) AS HoaDonPhien7_Mong0;
GO


-- ############################################################################
-- PHẦN 6. KIỂM TRA LIÊN PHẦN SAU KHI GỘP · Người viết: Trần Duy Nhân
-- T0-T12: số đối tượng sau khi tạo, các luồng nghiệp vụ đi qua trigger của nhiều người (thanh toán -> tích điểm
-- -> nâng hạng, trạng thái bàn, RB2, RB6, RB15).
-- ############################################################################

PRINT N'';
PRINT N'############ PHẦN 6. KIỂM TRA LIÊN PHẦN SAU KHI GỘP · Người viết: Trần Duy Nhân ############';
GO

SET NOCOUNT ON;
GO

-- ----------------------------------------------------------------------------
PRINT N'T0. Đủ đối tượng sau khi chạy file trigger (54 trigger, 3 view, 1 hàm)';
DECLARE @SoTrigger INT = (SELECT COUNT(*) FROM sys.triggers WHERE parent_class = 1 AND is_disabled = 0);
DECLARE @CoView INT = (SELECT COUNT(*) FROM sys.views WHERE name IN (N'v_QuanLyHoatDong', N'v_VaiTroSaiChu', N'v_TrangThaiBanSuyRa'));
DECLARE @CoHam INT = (SELECT COUNT(*) FROM sys.objects WHERE name = N'fn_NhanVienDangHoatDong' AND type = N'FN');
IF @SoTrigger = 54 AND @CoView = 3 AND @CoHam = 1
    PRINT N'  ĐẠT';
ELSE
    PRINT CONCAT(N'  KHÔNG ĐẠT: có ', @SoTrigger, N' trigger, ', @CoView, N' view, ', @CoHam, N' hàm');
GO

-- ----------------------------------------------------------------------------
PRINT N'T1. Thanh toán thật GIAO_DICH -> HOA_DON -> HOI_VIEN: ghi DiemCong, cộng điểm, nâng hạng (Khang + Phong)';
PRINT N'    (hóa đơn có giảm theo hạng; thu ngân lập hóa đơn bị khóa tài khoản trước khi khách trả, thanh toán vẫn phải đi được)';
BEGIN TRY
    BEGIN TRANSACTION;

    -- Hội viên MaKH 4 (phiên 7 đã kết thúc, chưa có hóa đơn) lên 990 điểm: vẫn hạng Bạch Kim (600-999)
    UPDATE dbo.HOI_VIEN SET DiemTichLuy = 990 WHERE MaKH = 4;

    DECLARE @TienGio DECIMAL(18,2), @TienMon DECIMAL(18,2), @PhanTram DECIMAL(5,2),
            @GiamHang DECIMAL(18,2), @Tong DECIMAL(18,2), @MaHD INT;

    SELECT @TienGio = CAST(ROUND(COALESCE(SUM(d.TienGio), 0), 0) AS DECIMAL(18,2))
    FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = 7;

    SELECT @TienMon = COALESCE(SUM(gm.ThanhTien), 0)
    FROM dbo.DONG_GOI_MON AS gm WHERE gm.MaPhien = 7 AND gm.TrangThaiPhucVu <> N'Đã hủy';

    SELECT @PhanTram = h.PhanTramGiamGia
    FROM dbo.HOI_VIEN AS hv JOIN dbo.HANG_THANH_VIEN AS h ON h.MaHang = hv.MaHang
    WHERE hv.MaKH = 4;

    SET @GiamHang = CAST(ROUND(@TienGio * @PhanTram / 100.0, 0) AS DECIMAL(18,2));
    SET @Tong = @TienGio + @TienMon - @GiamHang;

    INSERT INTO dbo.HOA_DON (MaPhien, MaNVLap, TienGioChoi, TienMon, TienGiam, TienGiamTheoHang, TienGiamKhuyenMai, TongPhaiTra)
    VALUES (7, 3, @TienGio, @TienMon, @GiamHang, @GiamHang, 0, @Tong);
    SET @MaHD = SCOPE_IDENTITY();

    UPDATE tk SET tk.TrangThai = N'Bị khóa'
    FROM dbo.TAI_KHOAN AS tk JOIN dbo.NHAN_VIEN AS nv ON nv.MaTK = tk.MaTK
    WHERE nv.MaNV = 3;

    INSERT INTO dbo.GIAO_DICH_THANH_TOAN (SoTien, PhuongThuc, TrangThai, MaHoaDon, MaNVXacNhan)
    VALUES (@Tong, N'Tiền mặt', N'Thành công', @MaHD, 4);

    DECLARE @DiemCongMongDoi INT = FLOOR(@Tong / 10000);
    DECLARE @DiemMoi INT = 990 + @DiemCongMongDoi;
    DECLARE @HangMongDoi INT = (SELECT TOP (1) MaHang FROM dbo.HANG_THANH_VIEN
                                WHERE DiemToiThieu <= @DiemMoi ORDER BY DiemToiThieu DESC);
    DECLARE @TrangThaiHD NVARCHAR(30), @DiemCong INT, @Diem INT, @Hang INT, @TrangThaiPhien NVARCHAR(50);
    SELECT @TrangThaiHD = TrangThaiThanhToan, @DiemCong = DiemCong FROM dbo.HOA_DON WHERE MaHoaDon = @MaHD;
    SELECT @Diem = DiemTichLuy, @Hang = MaHang FROM dbo.HOI_VIEN WHERE MaKH = 4;
    SELECT @TrangThaiPhien = TrangThai FROM dbo.PHIEN_CHOI WHERE MaPhien = 7;

    IF @TrangThaiHD = N'Đã thanh toán' AND @DiemCong = @DiemCongMongDoi AND @Diem = @DiemMoi
       AND @Hang = @HangMongDoi AND @TrangThaiPhien = N'Đã thanh toán'
        PRINT CONCAT(N'  ĐẠT: tổng ', @Tong, N' đ, DiemCong ', @DiemCong, N', điểm 990 -> ', @Diem, N', hạng -> ', @Hang);
    ELSE
        PRINT CONCAT(N'  KHÔNG ĐẠT: hóa đơn ', @TrangThaiHD, N', DiemCong ', @DiemCong, N' (mong ', @DiemCongMongDoi,
                     N'), điểm ', @Diem, N' (mong ', @DiemMoi, N'), hạng ', @Hang, N' (mong ', @HangMongDoi,
                     N'), phiên ', @TrangThaiPhien);

    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT: lỗi ', ERROR_NUMBER(), N' - ', ERROR_MESSAGE());
END CATCH;
GO

-- ----------------------------------------------------------------------------
PRINT N'T2. RB2: thu ngân bị khóa tài khoản không được lập hóa đơn (mong đợi lỗi 50111)';
BEGIN TRY
    BEGIN TRANSACTION;

    UPDATE tk SET tk.TrangThai = N'Bị khóa'
    FROM dbo.TAI_KHOAN AS tk JOIN dbo.NHAN_VIEN AS nv ON nv.MaTK = tk.MaTK
    WHERE nv.MaNV = 3;

    DECLARE @TienGio DECIMAL(18,2), @TienMon DECIMAL(18,2);
    SELECT @TienGio = CAST(ROUND(COALESCE(SUM(d.TienGio), 0), 0) AS DECIMAL(18,2))
    FROM dbo.DOAN_SU_DUNG_BAN AS d WHERE d.MaPhien = 8;
    SELECT @TienMon = COALESCE(SUM(gm.ThanhTien), 0)
    FROM dbo.DONG_GOI_MON AS gm WHERE gm.MaPhien = 8 AND gm.TrangThaiPhucVu <> N'Đã hủy';

    INSERT INTO dbo.HOA_DON (MaPhien, MaNVLap, TienGioChoi, TienMon, TienGiam, TongPhaiTra)
    VALUES (8, 3, @TienGio, @TienMon, 0, @TienGio + @TienMon);

    PRINT N'  KHÔNG ĐẠT: lệnh lập hóa đơn không bị chặn';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER() = 50111
        PRINT CONCAT(N'  ĐẠT: ', ERROR_MESSAGE());
    ELSE
        PRINT CONCAT(N'  KHÔNG ĐẠT: lỗi ', ERROR_NUMBER(), N' - ', ERROR_MESSAGE());
END CATCH;
GO

-- ----------------------------------------------------------------------------
PRINT N'T3. RB2: nhân viên đã nghỉ (MaNV 8) không được mở phiên (mong đợi 50111); nhân viên đang làm (MaNV 5) thì mở được';
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.PHIEN_CHOI (MaNVMoPhien, MaKH) VALUES (5, NULL);
    PRINT N'  ĐẠT: MaNV 5 mở được phiên';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT: MaNV 5 bị chặn, lỗi ', ERROR_NUMBER(), N' - ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.PHIEN_CHOI (MaNVMoPhien, MaKH) VALUES (8, NULL);
    PRINT N'  KHÔNG ĐẠT: MaNV 8 vẫn mở được phiên';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER() = 50111
        PRINT CONCAT(N'  ĐẠT: ', ERROR_MESSAGE());
    ELSE
        PRINT CONCAT(N'  KHÔNG ĐẠT: lỗi ', ERROR_NUMBER(), N' - ', ERROR_MESSAGE());
END CATCH;
GO

-- ----------------------------------------------------------------------------
PRINT N'T4. RB7: xác nhận phiếu đặt thì bàn giữ thành ''Đã đặt'', hủy phiếu thì bàn về ''Trống''';
BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @MaBan INT = (SELECT TOP (1) b.MaBan
                          FROM dbo.BAN AS b JOIN dbo.v_TrangThaiBanSuyRa AS v ON v.MaBan = b.MaBan
                          WHERE b.TrangThai = N'Trống' AND v.TrangThaiSuyRa = N'Trống'
                          ORDER BY b.MaBan);
    DECLARE @MaDat INT, @SauXacNhan NVARCHAR(30), @SauHuy NVARCHAR(30);

    INSERT INTO dbo.PHIEU_DAT_BAN (GioBatDauDuKien, GioKetThucDuKien, SoNguoi, KenhTiepNhan, MaKH, MaNVTiepNhan)
    VALUES ('2026-12-01T18:00:00', '2026-12-01T20:00:00', 2, N'Tại quầy', 9, 3);
    SET @MaDat = SCOPE_IDENTITY();
    INSERT INTO dbo.GIU_BAN (MaDatBan, MaBan) VALUES (@MaDat, @MaBan);

    UPDATE dbo.PHIEU_DAT_BAN SET TrangThai = N'Đã xác nhận' WHERE MaDatBan = @MaDat;
    SELECT @SauXacNhan = TrangThai FROM dbo.BAN WHERE MaBan = @MaBan;

    UPDATE dbo.PHIEU_DAT_BAN SET TrangThai = N'Đã hủy' WHERE MaDatBan = @MaDat;
    SELECT @SauHuy = TrangThai FROM dbo.BAN WHERE MaBan = @MaBan;

    IF @SauXacNhan = N'Đã đặt' AND @SauHuy = N'Trống'
        PRINT CONCAT(N'  ĐẠT: bàn ', @MaBan, N': Trống -> ', @SauXacNhan, N' -> ', @SauHuy);
    ELSE
        PRINT CONCAT(N'  KHÔNG ĐẠT: bàn ', @MaBan, N' sau xác nhận = ', @SauXacNhan, N', sau hủy = ', @SauHuy);

    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT: lỗi ', ERROR_NUMBER(), N' - ', ERROR_MESSAGE());
END CATCH;
GO

-- ----------------------------------------------------------------------------
PRINT N'T5. RB7: không sửa tay ''Trống'' thành ''Đang chơi'' (mong đợi 50476); quản lý vẫn đặt bảo trì rồi đưa về ''Trống'' được';
DECLARE @MaBan INT = (SELECT TOP (1) b.MaBan
                      FROM dbo.BAN AS b JOIN dbo.v_TrangThaiBanSuyRa AS v ON v.MaBan = b.MaBan
                      WHERE b.TrangThai = N'Trống' AND v.TrangThaiSuyRa = N'Trống'
                      ORDER BY b.MaBan);
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.BAN SET TrangThai = N'Đang chơi' WHERE MaBan = @MaBan;
    PRINT N'  KHÔNG ĐẠT: sửa tay không bị chặn';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER() = 50476
        PRINT CONCAT(N'  ĐẠT: ', ERROR_MESSAGE());
    ELSE
        PRINT CONCAT(N'  KHÔNG ĐẠT: lỗi ', ERROR_NUMBER(), N' - ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.BAN SET TrangThai = N'Đang bảo trì' WHERE MaBan = @MaBan;
    UPDATE dbo.BAN SET TrangThai = N'Trống' WHERE MaBan = @MaBan;
    PRINT N'  ĐẠT: bảo trì rồi đưa về Trống được';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT: lỗi ', ERROR_NUMBER(), N' - ', ERROR_MESSAGE());
END CATCH;
GO

-- ----------------------------------------------------------------------------
PRINT N'T6. RB15: không sửa DiemCong của hóa đơn đã thanh toán (mong đợi 50217)';
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.HOA_DON SET DiemCong = 999 WHERE MaHoaDon = 2;
    PRINT N'  KHÔNG ĐẠT: lệnh không bị chặn';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER() = 50217
        PRINT CONCAT(N'  ĐẠT: ', ERROR_MESSAGE());
    ELSE
        PRINT CONCAT(N'  KHÔNG ĐẠT: lỗi ', ERROR_NUMBER(), N' - ', ERROR_MESSAGE());
END CATCH;
GO

-- ----------------------------------------------------------------------------
PRINT N'T7. RB15: thêm hạng mới mốc 140 điểm thì hội viên MaKH 1 (150 điểm) được xếp sang hạng mới';
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @MaHangMoi INT, @HangKH1 INT;
    INSERT INTO dbo.HANG_THANH_VIEN (TenHang, DiemToiThieu, PhanTramGiamGia) VALUES (N'Bạc Plus (thử)', 140, 7);
    SET @MaHangMoi = SCOPE_IDENTITY();
    SELECT @HangKH1 = MaHang FROM dbo.HOI_VIEN WHERE MaKH = 1;
    IF @HangKH1 = @MaHangMoi
        PRINT CONCAT(N'  ĐẠT: MaKH 1 chuyển sang hạng ', @MaHangMoi);
    ELSE
        PRINT CONCAT(N'  KHÔNG ĐẠT: MaKH 1 đang ở hạng ', @HangKH1, N', mong ', @MaHangMoi);
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT: lỗi ', ERROR_NUMBER(), N' - ', ERROR_MESSAGE());
END CATCH;
GO

-- ----------------------------------------------------------------------------
PRINT N'T8. RB12/RB14: không xóa đoạn sử dụng bàn của phiên đã thanh toán (mong đợi bị chặn: 50545, hoặc 50486/50487 của RB8)';
BEGIN TRY
    BEGIN TRANSACTION;
    DELETE FROM dbo.DOAN_SU_DUNG_BAN WHERE MaPhien = 1;
    PRINT N'  KHÔNG ĐẠT: lệnh xóa không bị chặn';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER() IN (50545, 50486, 50487)
        PRINT CONCAT(N'  ĐẠT: lỗi ', ERROR_NUMBER(), N' - ', ERROR_MESSAGE());
    ELSE
        PRINT CONCAT(N'  KHÔNG ĐẠT: lỗi ', ERROR_NUMBER(), N' - ', ERROR_MESSAGE());
END CATCH;
GO

-- ============================================================================
-- Các phép thử cho những chỗ sửa khi gộp trigger (RB1 50112, RB6 50308/50309, RB15 DiemCong)
-- ============================================================================

-- ----------------------------------------------------------------------------
PRINT N'T9. RB1: gỡ tài khoản khỏi hội viên khi tài khoản còn vai trò Hội viên (mong đợi 50112)';
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.HOI_VIEN SET MaTK = NULL WHERE MaKH = 1;
    PRINT N'  KHÔNG ĐẠT: lệnh không bị chặn';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(CASE WHEN ERROR_NUMBER() = 50112 THEN N'  ĐẠT: ' ELSE N'  KHÔNG ĐẠT: lỗi ' END, ERROR_NUMBER(), N' - ', ERROR_MESSAGE());
END CATCH;
GO

-- ----------------------------------------------------------------------------
PRINT N'T10. RB6: phiên từ phiếu 4 (giữ bàn 3), đoạn đầu đánh số 2 nhưng dùng bàn 1 (mong đợi 50308)';
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @Phien INT;
    INSERT INTO dbo.PHIEN_CHOI (GioBatDau, MaDatBan, MaNVMoPhien, MaKH) VALUES ('2025-10-25 18:00', 4, 3, 3);
    SET @Phien = SCOPE_IDENTITY();
    INSERT INTO dbo.DOAN_SU_DUNG_BAN (MaPhien, SoThuTuDoan, GioBatDauDung, DonGiaApDung, MaBan, MaLoaiBan, SoThuTuKhung)
    VALUES (@Phien, 2, '2025-10-25 18:00', 100000, 1, 1, 5);
    PRINT N'  KHÔNG ĐẠT: lệnh không bị chặn';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(CASE WHEN ERROR_NUMBER() = 50308 THEN N'  ĐẠT: ' ELSE N'  KHÔNG ĐẠT: lỗi ' END, ERROR_NUMBER(), N' - ', ERROR_MESSAGE());
END CATCH;
GO

-- ----------------------------------------------------------------------------
PRINT N'T11. RB6: bỏ bàn giữ mà đoạn đầu tiên của phiên mở từ phiếu đang dùng (mong đợi 50309)';
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @Phien INT;
    INSERT INTO dbo.PHIEN_CHOI (GioBatDau, MaDatBan, MaNVMoPhien, MaKH) VALUES ('2025-10-25 18:00', 4, 3, 3);
    SET @Phien = SCOPE_IDENTITY();
    INSERT INTO dbo.DOAN_SU_DUNG_BAN (MaPhien, SoThuTuDoan, GioBatDauDung, DonGiaApDung, MaBan, MaLoaiBan, SoThuTuKhung)
    VALUES (@Phien, 1, '2025-10-25 18:00', 100000, 3, 1, 5);
    DELETE FROM dbo.GIU_BAN WHERE MaDatBan = 4 AND MaBan = 3;
    PRINT N'  KHÔNG ĐẠT: lệnh không bị chặn';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(CASE WHEN ERROR_NUMBER() = 50309 THEN N'  ĐẠT: ' ELSE N'  KHÔNG ĐẠT: lỗi ' END, ERROR_NUMBER(), N' - ', ERROR_MESSAGE());
END CATCH;
GO

-- ----------------------------------------------------------------------------
PRINT N'T12. RB15: hóa đơn chưa thanh toán lỡ có DiemCong = 5, khách trả đủ vẫn thanh toán được và DiemCong đúng công thức';
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @TienGio DECIMAL(18,2), @TienMon DECIMAL(18,2), @Giam DECIMAL(18,2), @Tong DECIMAL(18,2), @MaHD INT, @DiemCong INT;
    SELECT @TienGio = CAST(ROUND(SUM(TienGio), 0) AS DECIMAL(18,2)) FROM dbo.DOAN_SU_DUNG_BAN WHERE MaPhien = 7;
    SELECT @TienMon = COALESCE(SUM(ThanhTien), 0) FROM dbo.DONG_GOI_MON WHERE MaPhien = 7 AND TrangThaiPhucVu <> N'Đã hủy';
    SET @Giam = CAST(ROUND(@TienGio * 15 / 100.0, 0) AS DECIMAL(18,2));   -- MaKH 4 hạng Bạch Kim 15%
    SET @Tong = @TienGio + @TienMon - @Giam;
    INSERT INTO dbo.HOA_DON (ThoiDiemLap, MaPhien, MaNVLap, TienGioChoi, TienMon, TienGiam, TienGiamTheoHang, TienGiamKhuyenMai, TongPhaiTra, DiemCong)
    VALUES ('2025-10-24 22:35', 7, 3, @TienGio, @TienMon, @Giam, @Giam, 0, @Tong, 5);
    SET @MaHD = SCOPE_IDENTITY();
    INSERT INTO dbo.GIAO_DICH_THANH_TOAN (SoTien, PhuongThuc, TrangThai, MaHoaDon, MaNVXacNhan)
    VALUES (@Tong, N'Tiền mặt', N'Thành công', @MaHD, 4);
    SELECT @DiemCong = DiemCong FROM dbo.HOA_DON WHERE MaHoaDon = @MaHD;
    IF @DiemCong = FLOOR(@Tong / 10000)
        PRINT CONCAT(N'  ĐẠT: thanh toán được, DiemCong = ', @DiemCong);
    ELSE
        PRINT CONCAT(N'  KHÔNG ĐẠT: DiemCong = ', @DiemCong, N', mong ', FLOOR(@Tong / 10000));
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'  KHÔNG ĐẠT: lỗi ', ERROR_NUMBER(), N' - ', ERROR_MESSAGE());
END CATCH;
GO

PRINT N'Xong. Nếu có dòng KHÔNG ĐẠT, gửi nguyên tab Messages cho Nhân.';
GO
