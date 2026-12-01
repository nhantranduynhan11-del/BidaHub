-- ============================================================================
-- sql/03_trigger.sql: trigger của BidaHub (mục 2.2).
--
--   Trigger 1 (Trần Duy Nhân): kiểm tra ràng buộc RB1 trên DUOC_CAP, NHAN_VIEN, HOI_VIEN, VAI_TRO.
--   Trigger 2 (Phạm Phúc Khang): tính thuộc tính dẫn xuất PHIEU_NHAP.TongTien từ CHI_TIET_NHAP.
--
-- Thứ tự chạy: 00_tao_csdl.sql -> 01_bang.sql -> 02_du_lieu.sql -> file này (hoặc chạy chay_tat_ca.sql).
-- Chạy lại nhiều lần được: đầu file xóa mọi trigger đang có rồi tạo lại.
--
-- Quy ước viết:
--   * Trigger AFTER; đầu thân trigger RETURN sớm khi lệnh không đụng cột liên quan.
--   * Mỗi điều kiện một khối:  IF EXISTS (<dòng vi phạm>) THROW <mã>, N'RB<x> (BẢNG.Cột): <lỗi>.', 1;
--   * Không viết ROLLBACK trong trigger. Trong trigger SQL Server bật sẵn XACT_ABORT nên THROW hủy cả giao tác;
--     người gọi hủy giao tác trong CATCH bằng IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION.
--   * Ràng buộc kiểm được trên một dòng (CHECK, UNIQUE, NOT NULL) nằm ở 01_bang, không lặp lại ở đây.
--
-- Mã lỗi: RB1 50101-50106, 50112, 50113 (Nhân); PHIEU_NHAP.TongTien 50514 (Khang).
-- ============================================================================
USE BidaHub;
GO

-- Xóa mọi trigger trên bảng (kể cả trigger mang tên cũ) để CSDL chỉ còn đúng các trigger của file này.
DECLARE @Lenh NVARCHAR(MAX) = N'';
SELECT @Lenh += N'DROP TRIGGER ' + QUOTENAME(SCHEMA_NAME(o.schema_id)) + N'.' + QUOTENAME(t.name) + N';'
FROM sys.triggers AS t
JOIN sys.objects AS o ON o.object_id = t.object_id
WHERE t.parent_class = 1;
EXEC sys.sp_executesql @Lenh;
GO


-- ############################################################################
-- TRIGGER 1 (mục 2.2a) · Người viết: Trần Duy Nhân
-- RB1: vai trò cấp đúng loại chủ tài khoản; tài khoản không thuộc đồng thời nhân viên và hội viên.
-- ############################################################################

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


-- ############################################################################
-- TRIGGER 2 (mục 2.2b) · Người viết: Phạm Phúc Khang
-- Thuộc tính dẫn xuất PHIEU_NHAP.TongTien = SUM(SoLuongNhap * DonGiaNhap) của các dòng CHI_TIET_NHAP.
-- ############################################################################

-- ----------------------------------------------------------------------------
-- trg_CHI_TIET_NHAP_RB11_TinhTongTien  (trigger 2, mục 2.2.2)
--   RB11: tổng tiền phiếu bằng tổng số lượng nhân đơn giá các dòng nhập.
--   Tính: PHIEU_NHAP.TongTien = SUM(SoLuongNhap * DonGiaNhap) của các phiếu có dòng nhập thay đổi.
--   Chạy khi: INSERT, UPDATE, DELETE trên CHI_TIET_NHAP.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_CHI_TIET_NHAP_RB11_TinhTongTien
ON dbo.CHI_TIET_NHAP
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    WITH PhieuBiAnhHuong AS (
        SELECT MaPhieuNhap FROM inserted
        UNION
        SELECT MaPhieuNhap FROM deleted
    ),
    TongTienMoi AS (
        SELECT p.MaPhieuNhap,
               COALESCE(SUM(CAST(ct.SoLuongNhap AS DECIMAL(18,2)) * ct.DonGiaNhap), 0) AS TongTien
        FROM PhieuBiAnhHuong AS p
        LEFT JOIN dbo.CHI_TIET_NHAP AS ct ON ct.MaPhieuNhap = p.MaPhieuNhap
        GROUP BY p.MaPhieuNhap
    )
    UPDATE pn
    SET pn.TongTien = t.TongTien
    FROM dbo.PHIEU_NHAP AS pn
    JOIN TongTienMoi AS t ON t.MaPhieuNhap = pn.MaPhieuNhap;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_PHIEU_NHAP_RB11_KhoaTongTien
--   RB11: không sửa tay TongTien; giá trị phải bằng tổng tính lại từ CHI_TIET_NHAP.
--   Chạy khi: UPDATE(TongTien) trên PHIEU_NHAP.
--   Mã lỗi: 50514.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_PHIEU_NHAP_RB11_KhoaTongTien
ON dbo.PHIEU_NHAP
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TongTien) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               OUTER APPLY (SELECT COALESCE(SUM(CAST(ct.SoLuongNhap AS DECIMAL(18,2)) * ct.DonGiaNhap), 0) AS TongTinhLai
                            FROM dbo.CHI_TIET_NHAP AS ct
                            WHERE ct.MaPhieuNhap = i.MaPhieuNhap) AS t
               WHERE i.TongTien <> t.TongTinhLai)
        THROW 50514, N'RB11 (PHIEU_NHAP.TongTien): Tổng tiền phiếu nhập phải bằng tổng số lượng nhân đơn giá của các dòng nhập.', 1;
END;
GO
