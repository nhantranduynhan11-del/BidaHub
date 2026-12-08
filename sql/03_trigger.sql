USE BidaHub;
GO

-- VIEW: các tài khoản đang mang vai trò sai chủ (dữ liệu đúng thì rỗng)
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

-- TRIGGER 1 - DUOC_CAP: cấp vai trò đúng chủ. DELETE chỉ gỡ vai trò nên không cần
CREATE OR ALTER TRIGGER dbo.trg_DUOC_CAP_RB1_KiemTraVaiTro
ON dbo.DUOC_CAP
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    -- Lệnh sửa không đụng MaTK, MaVaiTro thì thoát
    IF NOT (UPDATE(MaTK) OR UPDATE(MaVaiTro)) RETURN;

    -- 50101: vai trò Quản lý -> phải là nhân viên chức vụ Quản lý
    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.VAI_TRO AS vt ON vt.MaVaiTro = i.MaVaiTro
               WHERE vt.TenVaiTro = N'Quản lý'
                 AND NOT EXISTS (SELECT 1 FROM dbo.NHAN_VIEN AS nv
                                 WHERE nv.MaTK = i.MaTK AND nv.ChucVu = N'Quản lý'))
        THROW 50101, N'RB1 (DUOC_CAP.MaVaiTro): Vai trò Quản lý chỉ được cấp cho tài khoản của nhân viên có chức vụ Quản lý.', 1;

    -- 50102: vai trò Hội viên -> phải là hội viên
    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.VAI_TRO AS vt ON vt.MaVaiTro = i.MaVaiTro
               WHERE vt.TenVaiTro = N'Hội viên'
                 AND NOT EXISTS (SELECT 1 FROM dbo.HOI_VIEN AS hv WHERE hv.MaTK = i.MaTK))
        THROW 50102, N'RB1 (DUOC_CAP.MaVaiTro): Vai trò Hội viên chỉ được cấp cho tài khoản của hội viên.', 1;

    -- 50103: Thu ngân, Phục vụ, Pha chế, Thủ kho -> phải là nhân viên
    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.VAI_TRO AS vt ON vt.MaVaiTro = i.MaVaiTro
               WHERE vt.TenVaiTro NOT IN (N'Quản lý', N'Hội viên')
                 AND NOT EXISTS (SELECT 1 FROM dbo.NHAN_VIEN AS nv WHERE nv.MaTK = i.MaTK))
        THROW 50103, N'RB1 (DUOC_CAP.MaVaiTro): Vai trò Thu ngân, Phục vụ, Pha chế, Thủ kho chỉ được cấp cho tài khoản của nhân viên.', 1;
END;
GO

-- TRIGGER 1 - NHAN_VIEN: thêm, sửa, xóa đều có thể làm sai
CREATE OR ALTER TRIGGER dbo.trg_NHAN_VIEN_RB1_TaiKhoan
ON dbo.NHAN_VIEN
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    -- Chỉ thoát khi sửa cột khác; DELETE (inserted rỗng) vẫn kiểm tra
    IF EXISTS (SELECT 1 FROM inserted) AND NOT (UPDATE(MaTK) OR UPDATE(ChucVu)) RETURN;

    -- 50104: tài khoản đã thuộc hội viên
    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.HOI_VIEN AS hv ON hv.MaTK = i.MaTK)
        THROW 50104, N'RB1 (NHAN_VIEN.MaTK): Tài khoản này đã thuộc về một hội viên, không gán cho nhân viên được.', 1;

    -- 50105: hạ chức vụ khi còn vai trò Quản lý
    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.DUOC_CAP AS dc ON dc.MaTK = i.MaTK
               JOIN dbo.VAI_TRO AS vt  ON vt.MaVaiTro = dc.MaVaiTro
               WHERE i.ChucVu <> N'Quản lý' AND vt.TenVaiTro = N'Quản lý')
        THROW 50105, N'RB1 (NHAN_VIEN.ChucVu): Nhân viên không giữ chức vụ Quản lý nhưng tài khoản vẫn mang vai trò Quản lý; hãy gỡ vai trò trước.', 1;

    -- 50107: tài khoản mới (inserted) hoặc bị bỏ lại (deleted) nằm trong view
    IF EXISTS (SELECT 1
               FROM dbo.v_VaiTroSaiChu AS v
               WHERE v.MaTK IN (SELECT MaTK FROM inserted UNION SELECT MaTK FROM deleted))
        THROW 50107, N'RB1 (NHAN_VIEN.MaTK): Sau thao tác này có tài khoản mang vai trò không hợp với chủ tài khoản; hãy gỡ vai trò trước.', 1;
END;
GO

-- TRIGGER 1 - HOI_VIEN: chỉ MaTK ảnh hưởng; chạy cả khi xóa dây chuyền từ KHACH_HANG
CREATE OR ALTER TRIGGER dbo.trg_HOI_VIEN_RB1_TaiKhoan
ON dbo.HOI_VIEN
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted) AND NOT UPDATE(MaTK) RETURN;

    -- 50106: tài khoản đã thuộc nhân viên
    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.NHAN_VIEN AS nv ON nv.MaTK = i.MaTK)
        THROW 50106, N'RB1 (HOI_VIEN.MaTK): Tài khoản này đã thuộc về một nhân viên, không gán cho hội viên được.', 1;

    -- 50107: ví dụ xóa hội viên mà tài khoản còn vai trò Hội viên
    IF EXISTS (SELECT 1
               FROM dbo.v_VaiTroSaiChu AS v
               WHERE v.MaTK IN (SELECT MaTK FROM inserted UNION SELECT MaTK FROM deleted))
        THROW 50107, N'RB1 (HOI_VIEN.MaTK): Sau thao tác này có tài khoản mang vai trò không hợp với chủ tài khoản; hãy gỡ vai trò trước.', 1;
END;
GO

-- TRIGGER 1 - VAI_TRO: 50108 cấm đổi tên, vì các kiểm tra nhận vai trò theo tên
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
        THROW 50108, N'RB1 (VAI_TRO.TenVaiTro): Không được đổi tên vai trò đã có vì tên vai trò quyết định quyền của mọi tài khoản được cấp.', 1;
END;
GO

-- TRIGGER 2 - CHI_TIET_NHAP: tự tính TongTien khi thêm, sửa, xóa dòng nhập
CREATE OR ALTER TRIGGER dbo.trg_CHI_TIET_NHAP_RB11_TinhTongTien
ON dbo.CHI_TIET_NHAP
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- B1: phiếu bị ảnh hưởng (cả mới và cũ)
    WITH PhieuBiAnhHuong AS (
        SELECT MaPhieuNhap FROM inserted
        UNION
        SELECT MaPhieuNhap FROM deleted
    ),
    -- B2: cộng lại từ đầu; hết dòng thì bằng 0
    TongTienMoi AS (
        SELECT p.MaPhieuNhap,
               COALESCE(SUM(CAST(ct.SoLuongNhap AS DECIMAL(18,2)) * ct.DonGiaNhap), 0) AS TongTien
        FROM PhieuBiAnhHuong AS p
        LEFT JOIN dbo.CHI_TIET_NHAP AS ct ON ct.MaPhieuNhap = p.MaPhieuNhap
        GROUP BY p.MaPhieuNhap
    )
    -- B3: ghi tổng mới vào PHIEU_NHAP
    UPDATE pn
    SET pn.TongTien = t.TongTien
    FROM dbo.PHIEU_NHAP AS pn
    JOIN TongTienMoi AS t ON t.MaPhieuNhap = pn.MaPhieuNhap;
END;
GO

-- TRIGGER 2 - PHIEU_NHAP: không cho điền hay sửa tay TongTien (50201)
CREATE OR ALTER TRIGGER dbo.trg_PHIEU_NHAP_RB11_KhoaTongTien
ON dbo.PHIEU_NHAP
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TongTien) RETURN;

    -- Tính lại tổng rồi so với số vừa ghi; trigger tự tính ghi đúng nên qua được
    IF EXISTS (SELECT 1
               FROM inserted AS i
               OUTER APPLY (SELECT COALESCE(SUM(CAST(ct.SoLuongNhap AS DECIMAL(18,2)) * ct.DonGiaNhap), 0) AS TongTinhLai
                            FROM dbo.CHI_TIET_NHAP AS ct
                            WHERE ct.MaPhieuNhap = i.MaPhieuNhap) AS t
               WHERE i.TongTien <> t.TongTinhLai)
        THROW 50201, N'RB11 (PHIEU_NHAP.TongTien): Tổng tiền phiếu nhập phải bằng tổng số lượng nhân đơn giá của các dòng nhập.', 1;
END;
GO
