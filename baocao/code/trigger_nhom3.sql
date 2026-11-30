-- ----------------------------------------------------------------------------
-- trg_KHUNG_GIA_RB4_KhongChongLan
--   RB4: các khung giá cùng loại bàn và cùng loại ngày áp dụng không chồng giờ
--        (giờ kết thúc sau giờ bắt đầu và đơn giá > 0 nằm ở CHECK của KHUNG_GIA).
--   Chạy khi: INSERT, UPDATE trên KHUNG_GIA.
--   Mã lỗi: 50301.
-- ----------------------------------------------------------------------------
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

-- ----------------------------------------------------------------------------
-- trg_PHIEU_DAT_BAN_RB5_RB6_KiemTraPhieu
--   RB5: mỗi khách tối đa 3 phiếu chờ xác nhận; phiếu đã xác nhận giữ ít nhất một bàn, không giữ bàn bảo trì
--        hoặc ngưng sử dụng, không chồng giờ với phiếu đã xác nhận khác trên cùng bàn.
--   RB6: phiếu đã mở phiên không được đổi sang khách khác.
--   Chạy khi: INSERT, UPDATE trên PHIEU_DAT_BAN.
--   Mã lỗi: 50302, 50303, 50304, 50305 (RB5); 50307 (RB6).
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_PHIEU_DAT_BAN_RB5_RB6_KiemTraPhieu
ON dbo.PHIEU_DAT_BAN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM dbo.PHIEU_DAT_BAN AS p
               WHERE p.TrangThai = N'Chờ xác nhận'
                 AND p.MaKH IN (SELECT MaKH FROM inserted WHERE TrangThai = N'Chờ xác nhận')
               GROUP BY p.MaKH
               HAVING COUNT(*) > 3)
        THROW 50302, N'RB5 (PHIEU_DAT_BAN.TrangThai): Mỗi khách hàng chỉ được có tối đa 3 phiếu đặt bàn đang chờ xác nhận.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               WHERE i.TrangThai = N'Đã xác nhận'
                 AND NOT EXISTS (SELECT 1 FROM dbo.GIU_BAN AS g WHERE g.MaDatBan = i.MaDatBan))
        THROW 50303, N'RB5 (PHIEU_DAT_BAN.TrangThai): Phiếu đặt bàn đã xác nhận phải giữ ít nhất một bàn.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.GIU_BAN AS g ON g.MaDatBan = i.MaDatBan
               JOIN dbo.BAN AS b     ON b.MaBan = g.MaBan
               WHERE i.TrangThai = N'Đã xác nhận'
                 AND b.TrangThai IN (N'Đang bảo trì', N'Ngưng sử dụng'))
        THROW 50304, N'RB5 (GIU_BAN.MaBan): Phiếu đặt bàn đã xác nhận không được giữ bàn đang bảo trì hoặc ngưng sử dụng.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.GIU_BAN AS g1       ON g1.MaDatBan = i.MaDatBan
               JOIN dbo.GIU_BAN AS g2       ON g2.MaBan = g1.MaBan AND g2.MaDatBan <> i.MaDatBan
               JOIN dbo.PHIEU_DAT_BAN AS p2 ON p2.MaDatBan = g2.MaDatBan
               WHERE i.TrangThai = N'Đã xác nhận'
                 AND p2.TrangThai = N'Đã xác nhận'
                 AND i.GioBatDauDuKien < p2.GioKetThucDuKien
                 AND p2.GioBatDauDuKien < i.GioKetThucDuKien)
        THROW 50305, N'RB5 (GIU_BAN.MaBan): Một bàn không được giữ cho hai phiếu đã xác nhận có khoảng giờ dự kiến chồng nhau.', 1;

    IF UPDATE(MaKH)
       AND EXISTS (SELECT 1
                   FROM inserted AS i
                   JOIN dbo.PHIEN_CHOI AS pc ON pc.MaDatBan = i.MaDatBan
                   WHERE pc.MaKH IS NULL OR pc.MaKH <> i.MaKH)
        THROW 50307, N'RB6 (PHIEU_DAT_BAN.MaKH): Phiếu đặt bàn đã mở phiên không được đổi sang khách hàng khác.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_GIU_BAN_RB5_ThemSuaBanGiu
--   RB5: không giữ bàn bảo trì hoặc ngưng sử dụng; một bàn không giữ cho hai phiếu đã xác nhận chồng giờ.
--   Chạy khi: INSERT, UPDATE trên GIU_BAN.
--   Mã lỗi: 50304, 50305.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_GIU_BAN_RB5_ThemSuaBanGiu
ON dbo.GIU_BAN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.PHIEU_DAT_BAN AS p ON p.MaDatBan = i.MaDatBan
               JOIN dbo.BAN AS b           ON b.MaBan = i.MaBan
               WHERE p.TrangThai IN (N'Chờ xác nhận', N'Đã xác nhận')
                 AND b.TrangThai IN (N'Đang bảo trì', N'Ngưng sử dụng'))
        THROW 50304, N'RB5 (GIU_BAN.MaBan): Không được giữ bàn đang bảo trì hoặc ngưng sử dụng.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.PHIEU_DAT_BAN AS p1 ON p1.MaDatBan = i.MaDatBan
               JOIN dbo.GIU_BAN AS g2       ON g2.MaBan = i.MaBan AND g2.MaDatBan <> i.MaDatBan
               JOIN dbo.PHIEU_DAT_BAN AS p2 ON p2.MaDatBan = g2.MaDatBan
               WHERE p1.TrangThai = N'Đã xác nhận'
                 AND p2.TrangThai = N'Đã xác nhận'
                 AND p1.GioBatDauDuKien < p2.GioKetThucDuKien
                 AND p2.GioBatDauDuKien < p1.GioKetThucDuKien)
        THROW 50305, N'RB5 (GIU_BAN.MaBan): Một bàn không được giữ cho hai phiếu đã xác nhận có khoảng giờ dự kiến chồng nhau.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_GIU_BAN_RB5_RB6_BoBanGiu
--   RB5: phiếu đã xác nhận không được mất bàn giữ cuối cùng.
--   RB6: không bỏ bàn giữ mà đoạn đầu tiên của phiên mở từ phiếu đó đang dùng.
--   Chạy khi: DELETE, UPDATE trên GIU_BAN (bảng deleted là các dòng giữ bàn bị bỏ).
--   Mã lỗi: 50303, 50309.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_GIU_BAN_RB5_RB6_BoBanGiu
ON dbo.GIU_BAN
AFTER DELETE, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM deleted AS d
               JOIN dbo.PHIEU_DAT_BAN AS p ON p.MaDatBan = d.MaDatBan
               WHERE p.TrangThai = N'Đã xác nhận'
                 AND NOT EXISTS (SELECT 1 FROM dbo.GIU_BAN AS g WHERE g.MaDatBan = p.MaDatBan))
        THROW 50303, N'RB5 (GIU_BAN.MaBan): Không được bỏ bàn giữ cuối cùng của phiếu đặt bàn đã xác nhận.', 1;

    -- Đoạn đầu tiên của phiên = đoạn không có đoạn nào khác cùng phiên bắt đầu sớm hơn
    IF EXISTS (SELECT 1
               FROM deleted AS d
               JOIN dbo.PHIEN_CHOI AS pc      ON pc.MaDatBan = d.MaDatBan
               JOIN dbo.DOAN_SU_DUNG_BAN AS o ON o.MaPhien = pc.MaPhien AND o.MaBan = d.MaBan
               WHERE NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS o2
                                 WHERE o2.MaPhien = o.MaPhien AND o2.GioBatDauDung < o.GioBatDauDung)
                 AND NOT EXISTS (SELECT 1 FROM dbo.GIU_BAN AS g
                                 WHERE g.MaDatBan = d.MaDatBan AND g.MaBan = d.MaBan))
        THROW 50309, N'RB6 (GIU_BAN.MaBan): Không được bỏ bàn giữ mà đoạn sử dụng bàn đầu tiên của phiên mở từ phiếu này đang dùng.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_BAN_RB5_BaoTriBanDangGiu
--   RB5: bàn đang được giữ cho phiếu đã xác nhận không chuyển sang bảo trì hoặc ngưng sử dụng.
--   Chạy khi: UPDATE(TrangThai) trên BAN.
--   Mã lỗi: 50304.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_BAN_RB5_BaoTriBanDangGiu
ON dbo.BAN
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TrangThai) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.GIU_BAN AS g       ON g.MaBan = i.MaBan
               JOIN dbo.PHIEU_DAT_BAN AS p ON p.MaDatBan = g.MaDatBan
               WHERE i.TrangThai IN (N'Đang bảo trì', N'Ngưng sử dụng')
                 AND p.TrangThai = N'Đã xác nhận')
        THROW 50304, N'RB5 (BAN.TrangThai): Bàn đang được giữ cho phiếu đã xác nhận không được chuyển sang bảo trì hoặc ngưng sử dụng.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_PHIEN_CHOI_RB6_TuPhieuDatBan
--   RB6: chỉ mở phiên từ phiếu đã xác nhận (phiếu đã hủy, không đến, đã chuyển thành phiên hoặc còn chờ thì không);
--        phiên thuộc đúng khách của phiếu; đổi phiếu của phiên đã có đoạn thì đoạn đầu tiên phải dùng bàn phiếu mới giữ.
--   Tính: phiếu vừa được dùng chuyển sang 'Đã chuyển thành phiên'.
--   Chạy khi: INSERT, UPDATE trên PHIEN_CHOI có MaDatBan.
--   Mã lỗi: 50306, 50307, 50308.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_PHIEN_CHOI_RB6_TuPhieuDatBan
ON dbo.PHIEN_CHOI
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted WHERE MaDatBan IS NOT NULL) RETURN;

    -- Phiên mới, hoặc phiên vừa đổi sang phiếu khác
    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d      ON d.MaPhien = i.MaPhien
               JOIN dbo.PHIEU_DAT_BAN AS p ON p.MaDatBan = i.MaDatBan
               WHERE (d.MaPhien IS NULL OR ISNULL(d.MaDatBan, -1) <> i.MaDatBan)
                 AND p.TrangThai <> N'Đã xác nhận')
        THROW 50306, N'RB6 (PHIEN_CHOI.MaDatBan): Chỉ mở phiên từ phiếu đặt bàn đã xác nhận; phiếu chờ xác nhận, đã hủy, không đến hoặc đã chuyển thành phiên thì không dùng được.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.PHIEU_DAT_BAN AS p ON p.MaDatBan = i.MaDatBan
               WHERE i.MaKH IS NULL OR i.MaKH <> p.MaKH)
        THROW 50307, N'RB6 (PHIEN_CHOI.MaKH): Phiên mở từ phiếu đặt bàn phải thuộc đúng khách hàng của phiếu.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN deleted AS d              ON d.MaPhien = i.MaPhien
               JOIN dbo.DOAN_SU_DUNG_BAN AS o ON o.MaPhien = i.MaPhien
               WHERE ISNULL(d.MaDatBan, -1) <> i.MaDatBan
                 AND NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS o2
                                 WHERE o2.MaPhien = o.MaPhien AND o2.GioBatDauDung < o.GioBatDauDung)
                 AND NOT EXISTS (SELECT 1 FROM dbo.GIU_BAN AS g
                                 WHERE g.MaDatBan = i.MaDatBan AND g.MaBan = o.MaBan))
        THROW 50308, N'RB6 (PHIEN_CHOI.MaDatBan): Đoạn sử dụng bàn đầu tiên của phiên phải dùng một bàn mà phiếu đặt bàn mới giữ.', 1;

    UPDATE p
    SET p.TrangThai = N'Đã chuyển thành phiên'
    FROM dbo.PHIEU_DAT_BAN AS p
    JOIN inserted AS i ON i.MaDatBan = p.MaDatBan
    WHERE p.TrangThai = N'Đã xác nhận';
END;
GO

-- ----------------------------------------------------------------------------
-- trg_DOAN_SU_DUNG_BAN_RB6_DoanDauTien
--   RB6: đoạn đầu tiên (giờ bắt đầu sớm nhất) của phiên mở từ phiếu đặt bàn phải dùng một bàn phiếu đã giữ.
--   Chạy khi: INSERT, UPDATE trên DOAN_SU_DUNG_BAN.
--   Mã lỗi: 50308.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_DOAN_SU_DUNG_BAN_RB6_DoanDauTien
ON dbo.DOAN_SU_DUNG_BAN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.PHIEN_CHOI AS pc ON pc.MaPhien = i.MaPhien
               WHERE pc.MaDatBan IS NOT NULL
                 AND NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS o
                                 WHERE o.MaPhien = i.MaPhien AND o.GioBatDauDung < i.GioBatDauDung)
                 AND NOT EXISTS (SELECT 1 FROM dbo.GIU_BAN AS g
                                 WHERE g.MaDatBan = pc.MaDatBan AND g.MaBan = i.MaBan))
        THROW 50308, N'RB6 (DOAN_SU_DUNG_BAN.MaBan): Đoạn sử dụng bàn đầu tiên của phiên mở từ phiếu đặt bàn phải dùng một trong các bàn phiếu đã giữ.', 1;
END;
GO
