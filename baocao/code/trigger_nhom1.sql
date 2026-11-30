-- ----------------------------------------------------------------------------
-- fn_NhanVienDangHoatDong (RB2): 1 nếu nhân viên đang làm và tài khoản đang hoạt động, ngược lại 0.
-- ----------------------------------------------------------------------------
CREATE OR ALTER FUNCTION dbo.fn_NhanVienDangHoatDong (@MaNV INT)
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1
                             FROM dbo.NHAN_VIEN AS nv
                             JOIN dbo.TAI_KHOAN AS tk ON tk.MaTK = nv.MaTK
                             WHERE nv.MaNV = @MaNV
                               AND nv.TinhTrangLamViec = N'Đang làm'
                               AND tk.TrangThai = N'Hoạt động')
                THEN 1 ELSE 0 END;
END;
GO

-- ----------------------------------------------------------------------------
-- v_QuanLyHoatDong (RB2): các quản lý còn dùng được; luôn phải còn ít nhất một dòng.
-- ----------------------------------------------------------------------------
CREATE OR ALTER VIEW dbo.v_QuanLyHoatDong
AS
SELECT nv.MaNV, tk.MaTK
FROM dbo.NHAN_VIEN AS nv
JOIN dbo.TAI_KHOAN AS tk ON tk.MaTK = nv.MaTK
JOIN dbo.DUOC_CAP AS dc  ON dc.MaTK = tk.MaTK
JOIN dbo.VAI_TRO AS vt   ON vt.MaVaiTro = dc.MaVaiTro
WHERE nv.ChucVu = N'Quản lý'
  AND nv.TinhTrangLamViec = N'Đang làm'
  AND tk.TrangThai = N'Hoạt động'
  AND vt.TenVaiTro = N'Quản lý';
GO

-- ----------------------------------------------------------------------------
-- v_VaiTroSaiChu (RB1): các cặp (tài khoản, vai trò) sai loại chủ; dữ liệu đúng thì view rỗng.
-- ----------------------------------------------------------------------------
CREATE OR ALTER VIEW dbo.v_VaiTroSaiChu
AS
SELECT dc.MaTK, vt.TenVaiTro
FROM dbo.DUOC_CAP AS dc
JOIN dbo.VAI_TRO AS vt        ON vt.MaVaiTro = dc.MaVaiTro
LEFT JOIN dbo.NHAN_VIEN AS nv ON nv.MaTK = dc.MaTK
LEFT JOIN dbo.HOI_VIEN AS hv  ON hv.MaTK = dc.MaTK
WHERE (vt.TenVaiTro = N'Quản lý'  AND (nv.MaNV IS NULL OR nv.ChucVu <> N'Quản lý'))
   OR (vt.TenVaiTro = N'Hội viên' AND hv.MaKH IS NULL)
   OR (vt.TenVaiTro NOT IN (N'Quản lý', N'Hội viên') AND nv.MaNV IS NULL);
GO

-- ----------------------------------------------------------------------------
-- trg_DUOC_CAP_RB1_KiemTraVaiTro
--   RB1: vai trò Quản lý chỉ cấp cho nhân viên có chức vụ Quản lý, vai trò Hội viên chỉ cấp cho hội viên,
--        các vai trò còn lại chỉ cấp cho nhân viên.
--   Chạy khi: INSERT, UPDATE(MaTK, MaVaiTro) trên DUOC_CAP.
--   Mã lỗi: 50101 Quản lý, 50102 Hội viên, 50103 vai trò khác.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_DUOC_CAP_RB1_KiemTraVaiTro
ON dbo.DUOC_CAP
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT (UPDATE(MaTK) OR UPDATE(MaVaiTro)) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.VAI_TRO AS vt ON vt.MaVaiTro = i.MaVaiTro
               WHERE vt.TenVaiTro = N'Quản lý'
                 AND NOT EXISTS (SELECT 1 FROM dbo.NHAN_VIEN AS nv
                                 WHERE nv.MaTK = i.MaTK AND nv.ChucVu = N'Quản lý'))
        THROW 50101, N'RB1 (DUOC_CAP.MaVaiTro): Vai trò Quản lý chỉ được cấp cho tài khoản của nhân viên có chức vụ Quản lý.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.VAI_TRO AS vt ON vt.MaVaiTro = i.MaVaiTro
               WHERE vt.TenVaiTro = N'Hội viên'
                 AND NOT EXISTS (SELECT 1 FROM dbo.HOI_VIEN AS hv WHERE hv.MaTK = i.MaTK))
        THROW 50102, N'RB1 (DUOC_CAP.MaVaiTro): Vai trò Hội viên chỉ được cấp cho tài khoản của hội viên.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.VAI_TRO AS vt ON vt.MaVaiTro = i.MaVaiTro
               WHERE vt.TenVaiTro NOT IN (N'Quản lý', N'Hội viên')
                 AND NOT EXISTS (SELECT 1 FROM dbo.NHAN_VIEN AS nv WHERE nv.MaTK = i.MaTK))
        THROW 50103, N'RB1 (DUOC_CAP.MaVaiTro): Vai trò Thu ngân, Phục vụ, Pha chế, Thủ kho chỉ được cấp cho tài khoản của nhân viên.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_NHAN_VIEN_RB1_TaiKhoan
--   RB1: tài khoản không thuộc đồng thời nhân viên và hội viên; vai trò của tài khoản phải hợp với chủ.
--   Chạy khi: INSERT, UPDATE(MaTK, ChucVu), DELETE trên NHAN_VIEN.
--   Mã lỗi: 50104 tài khoản đang thuộc hội viên, 50105 hạ chức vụ khi còn vai trò Quản lý,
--           50112 tài khoản mới hoặc tài khoản bị bỏ lại còn vai trò sai loại chủ.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_NHAN_VIEN_RB1_TaiKhoan
ON dbo.NHAN_VIEN
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted) AND NOT (UPDATE(MaTK) OR UPDATE(ChucVu)) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.HOI_VIEN AS hv ON hv.MaTK = i.MaTK)
        THROW 50104, N'RB1 (NHAN_VIEN.MaTK): Tài khoản này đã thuộc về một hội viên, không gán cho nhân viên được.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.DUOC_CAP AS dc ON dc.MaTK = i.MaTK
               JOIN dbo.VAI_TRO AS vt  ON vt.MaVaiTro = dc.MaVaiTro
               WHERE i.ChucVu <> N'Quản lý' AND vt.TenVaiTro = N'Quản lý')
        THROW 50105, N'RB1 (NHAN_VIEN.ChucVu): Nhân viên không giữ chức vụ Quản lý nhưng tài khoản vẫn mang vai trò Quản lý; hãy gỡ vai trò trước.', 1;

    -- deleted chứa tài khoản cũ bị tách khỏi nhân viên (đổi MaTK hoặc xóa nhân viên)
    IF EXISTS (SELECT 1
               FROM dbo.v_VaiTroSaiChu AS v
               WHERE v.MaTK IN (SELECT MaTK FROM inserted UNION SELECT MaTK FROM deleted))
        THROW 50112, N'RB1 (NHAN_VIEN.MaTK): Sau thao tác này có tài khoản mang vai trò không hợp với chủ tài khoản; hãy gỡ vai trò trước.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_HOI_VIEN_RB1_TaiKhoan
--   RB1: như trg_NHAN_VIEN_RB1_TaiKhoan, phía hội viên.
--   Chạy khi: INSERT, UPDATE(MaTK), DELETE trên HOI_VIEN (kể cả xóa dây chuyền từ KHACH_HANG).
--   Mã lỗi: 50106 tài khoản đang thuộc nhân viên, 50112 tài khoản còn vai trò sai loại chủ.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_HOI_VIEN_RB1_TaiKhoan
ON dbo.HOI_VIEN
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted) AND NOT UPDATE(MaTK) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.NHAN_VIEN AS nv ON nv.MaTK = i.MaTK)
        THROW 50106, N'RB1 (HOI_VIEN.MaTK): Tài khoản này đã thuộc về một nhân viên, không gán cho hội viên được.', 1;

    -- deleted chứa tài khoản cũ bị tách khỏi hội viên (đổi MaTK, gỡ MaTK hoặc xóa hội viên)
    IF EXISTS (SELECT 1
               FROM dbo.v_VaiTroSaiChu AS v
               WHERE v.MaTK IN (SELECT MaTK FROM inserted UNION SELECT MaTK FROM deleted))
        THROW 50112, N'RB1 (HOI_VIEN.MaTK): Sau thao tác này có tài khoản mang vai trò không hợp với chủ tài khoản; hãy gỡ vai trò trước.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_VAI_TRO_RB1_KhongDoiTen
--   RB1, RB2: mọi kiểm tra nhận diện vai trò bằng tên, nên đổi tên vai trò làm đổi quyền của mọi tài khoản được cấp.
--   MaVaiTro là IDENTITY và được khóa ngoại tham chiếu nên không cần kiểm tra.
--   Chạy khi: UPDATE(TenVaiTro) trên VAI_TRO.
--   Mã lỗi: 50113.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_VAI_TRO_RB1_KhongDoiTen
ON dbo.VAI_TRO
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TenVaiTro) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN deleted AS d ON d.MaVaiTro = i.MaVaiTro
               WHERE d.TenVaiTro <> i.TenVaiTro)
        THROW 50113, N'RB1 (VAI_TRO.TenVaiTro): Không được đổi tên vai trò đã có vì tên vai trò quyết định quyền của mọi tài khoản được cấp.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_TAI_KHOAN_RB2_GiuQuanLyCuoi, trg_NHAN_VIEN_RB2_GiuQuanLyCuoi, trg_DUOC_CAP_RB2_GiuQuanLyCuoi
--   RB2: hệ thống luôn còn ít nhất một quản lý đang hoạt động (v_QuanLyHoatDong không rỗng).
--   Ba bảng chứa các cột mà view dùng, nên mỗi bảng một trigger; cả ba hỏi cùng một câu
--   "sau lệnh này view còn dòng nào không". INSERT không làm giảm số quản lý nên không xét.
--   Chạy khi: TAI_KHOAN  UPDATE(TrangThai), DELETE
--             NHAN_VIEN  UPDATE(TinhTrangLamViec, ChucVu, MaTK), DELETE
--             DUOC_CAP   UPDATE(MaTK, MaVaiTro), DELETE
--   Mã lỗi: 50107.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_TAI_KHOAN_RB2_GiuQuanLyCuoi
ON dbo.TAI_KHOAN
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted) AND NOT UPDATE(TrangThai) RETURN;

    IF NOT EXISTS (SELECT 1 FROM dbo.v_QuanLyHoatDong)
        THROW 50107, N'RB2 (TAI_KHOAN.TrangThai): Hệ thống phải còn ít nhất một quản lý đang hoạt động; không được khóa hoặc xóa tài khoản quản lý cuối cùng.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_NHAN_VIEN_RB2_GiuQuanLyCuoi
ON dbo.NHAN_VIEN
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted)
       AND NOT (UPDATE(TinhTrangLamViec) OR UPDATE(ChucVu) OR UPDATE(MaTK)) RETURN;

    IF NOT EXISTS (SELECT 1 FROM dbo.v_QuanLyHoatDong)
        THROW 50107, N'RB2 (NHAN_VIEN.TinhTrangLamViec): Hệ thống phải còn ít nhất một quản lý đang hoạt động; không được cho nghỉ, hạ chức vụ hoặc đổi tài khoản của quản lý cuối cùng.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_DUOC_CAP_RB2_GiuQuanLyCuoi
ON dbo.DUOC_CAP
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted) AND NOT (UPDATE(MaTK) OR UPDATE(MaVaiTro)) RETURN;

    IF NOT EXISTS (SELECT 1 FROM dbo.v_QuanLyHoatDong)
        THROW 50107, N'RB2 (DUOC_CAP.MaVaiTro): Hệ thống phải còn ít nhất một quản lý đang hoạt động; không được gỡ vai trò Quản lý của quản lý cuối cùng.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_PHIEN_CHOI_RB2_NhanVienMoPhien, trg_DONG_GOI_MON_RB2_NhanVienGhiMon, trg_PHIEU_NHAP_RB2_NhanVienLapPhieu,
-- trg_HOA_DON_RB2_NhanVienLapHoaDon, trg_GIAO_DICH_THANH_TOAN_RB2_NhanVienXacNhan
--   RB2: nhân viên đã nghỉ hoặc tài khoản bị khóa không được mở phiên, ghi gọi món, lập phiếu nhập,
--        lập hóa đơn, xác nhận thanh toán (dùng fn_NhanVienDangHoatDong).
--   Chỉ xét dòng mới hoặc dòng đổi người thực hiện, để dữ liệu cũ của người đã nghỉ vẫn xử lý tiếp được
--   (ví dụ hóa đơn do thu ngân đã nghỉ lập vẫn thanh toán được).
--   Chạy khi: INSERT, UPDATE(cột mã nhân viên) trên từng bảng.
--   Mã lỗi: 50111.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_PHIEN_CHOI_RB2_NhanVienMoPhien
ON dbo.PHIEN_CHOI
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(MaNVMoPhien) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d ON d.MaPhien = i.MaPhien
               WHERE (d.MaPhien IS NULL OR d.MaNVMoPhien <> i.MaNVMoPhien)
                 AND dbo.fn_NhanVienDangHoatDong(i.MaNVMoPhien) = 0)
        THROW 50111, N'RB2 (PHIEN_CHOI.MaNVMoPhien): Nhân viên đã nghỉ việc hoặc tài khoản bị khóa không được mở phiên chơi.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_DONG_GOI_MON_RB2_NhanVienGhiMon
ON dbo.DONG_GOI_MON
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(MaNVGhiNhan) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d ON d.MaPhien = i.MaPhien AND d.SoThuTuDong = i.SoThuTuDong
               WHERE (d.MaPhien IS NULL OR d.MaNVGhiNhan <> i.MaNVGhiNhan)
                 AND dbo.fn_NhanVienDangHoatDong(i.MaNVGhiNhan) = 0)
        THROW 50111, N'RB2 (DONG_GOI_MON.MaNVGhiNhan): Nhân viên đã nghỉ việc hoặc tài khoản bị khóa không được ghi gọi món.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_PHIEU_NHAP_RB2_NhanVienLapPhieu
ON dbo.PHIEU_NHAP
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(MaNVLap) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d ON d.MaPhieuNhap = i.MaPhieuNhap
               WHERE (d.MaPhieuNhap IS NULL OR d.MaNVLap <> i.MaNVLap)
                 AND dbo.fn_NhanVienDangHoatDong(i.MaNVLap) = 0)
        THROW 50111, N'RB2 (PHIEU_NHAP.MaNVLap): Nhân viên đã nghỉ việc hoặc tài khoản bị khóa không được lập phiếu nhập.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_HOA_DON_RB2_NhanVienLapHoaDon
ON dbo.HOA_DON
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(MaNVLap) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d ON d.MaHoaDon = i.MaHoaDon
               WHERE (d.MaHoaDon IS NULL OR d.MaNVLap <> i.MaNVLap)
                 AND dbo.fn_NhanVienDangHoatDong(i.MaNVLap) = 0)
        THROW 50111, N'RB2 (HOA_DON.MaNVLap): Nhân viên đã nghỉ việc hoặc tài khoản bị khóa không được lập hóa đơn.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_GIAO_DICH_THANH_TOAN_RB2_NhanVienXacNhan
ON dbo.GIAO_DICH_THANH_TOAN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(MaNVXacNhan) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d ON d.MaGD = i.MaGD
               WHERE (d.MaGD IS NULL OR d.MaNVXacNhan <> i.MaNVXacNhan)
                 AND dbo.fn_NhanVienDangHoatDong(i.MaNVXacNhan) = 0)
        THROW 50111, N'RB2 (GIAO_DICH_THANH_TOAN.MaNVXacNhan): Nhân viên đã nghỉ việc hoặc tài khoản bị khóa không được xác nhận thanh toán.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_NHAN_VIEN_RB3_GiamSat
--   RB3: người giám sát phải có chức vụ Quản lý và quan hệ giám sát không tạo vòng lặp
--        (đủ 18 tuổi và không tự giám sát nằm ở CHECK của NHAN_VIEN).
--   Chạy khi: INSERT, UPDATE(MaNVGiamSat, ChucVu) trên NHAN_VIEN.
--   Mã lỗi: 50108 người giám sát không phải Quản lý, 50109 hạ chức vụ người đang giám sát người khác,
--           50110 vòng lặp.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_NHAN_VIEN_RB3_GiamSat
ON dbo.NHAN_VIEN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT (UPDATE(MaNVGiamSat) OR UPDATE(ChucVu)) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.NHAN_VIEN AS gs ON gs.MaNV = i.MaNVGiamSat
               WHERE gs.ChucVu <> N'Quản lý')
        THROW 50108, N'RB3 (NHAN_VIEN.MaNVGiamSat): Người giám sát phải có chức vụ Quản lý.', 1;

    -- Người vừa bị hạ chức vụ không còn là Quản lý mà cấp dưới vẫn trỏ tới (cấp dưới không nằm trong inserted)
    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.NHAN_VIEN AS cd ON cd.MaNVGiamSat = i.MaNV
               WHERE i.ChucVu <> N'Quản lý')
        THROW 50109, N'RB3 (NHAN_VIEN.ChucVu): Nhân viên đang giám sát người khác phải giữ chức vụ Quản lý.', 1;

    -- Leo ngược dây giám sát từ mỗi dòng vừa ghi: gặp lại chính nó, hoặc đi đủ @SoNV bước mà chưa tới
    -- đỉnh (dây không vòng chỉ dài tối đa @SoNV - 1 bước), thì có vòng. CTE không đặt được trong IF EXISTS
    -- nên ghi kết quả vào biến @CoVong.
    DECLARE @SoNV INT = (SELECT COUNT(*) FROM dbo.NHAN_VIEN), @CoVong BIT = 0;

    WITH Chuoi AS (
        SELECT i.MaNV AS Goc, i.MaNVGiamSat AS Cur, 1 AS Buoc
        FROM inserted AS i
        WHERE i.MaNVGiamSat IS NOT NULL
        UNION ALL
        SELECT c.Goc, nv.MaNVGiamSat, c.Buoc + 1
        FROM Chuoi AS c
        JOIN dbo.NHAN_VIEN AS nv ON nv.MaNV = c.Cur
        WHERE nv.MaNVGiamSat IS NOT NULL AND c.Cur <> c.Goc AND c.Buoc < @SoNV
    )
    SELECT @CoVong = 1
    FROM Chuoi
    WHERE Cur = Goc OR Buoc >= @SoNV
    OPTION (MAXRECURSION 0);

    IF @CoVong = 1
        THROW 50110, N'RB3 (NHAN_VIEN.MaNVGiamSat): Quan hệ giám sát không được tạo thành vòng lặp.', 1;
END;
GO
