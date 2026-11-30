-- ----------------------------------------------------------------------------
-- trg_PHIEU_NHAP_RB11_NguoiLap
--   RB11: chỉ nhân viên có chức vụ Thủ kho hoặc Quản lý mới được lập phiếu nhập.
--   Chạy khi: INSERT, UPDATE(MaNVLap) trên PHIEU_NHAP (chỉ xét phiếu mới hoặc đổi người lập).
--   Mã lỗi: 50512.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_PHIEU_NHAP_RB11_NguoiLap
ON dbo.PHIEU_NHAP
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(MaNVLap) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d   ON d.MaPhieuNhap = i.MaPhieuNhap
               JOIN dbo.NHAN_VIEN AS nv ON nv.MaNV = i.MaNVLap
               WHERE (d.MaPhieuNhap IS NULL OR d.MaNVLap <> i.MaNVLap)
                 AND nv.ChucVu NOT IN (N'Thủ kho', N'Quản lý'))
        THROW 50512, N'RB11 (PHIEU_NHAP.MaNVLap): Người lập phiếu nhập phải có chức vụ Thủ kho hoặc Quản lý.', 1;
END;
GO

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
-- trg_CHI_TIET_NHAP_RB11_CapNhatTonKho
--   RB11: lập phiếu thì số lượng tồn của từng mặt hàng tăng đúng bằng số lượng nhập
--         (sửa, xóa dòng nhập thì điều chỉnh theo chênh lệch); tồn kho không được âm.
--   Tính: MAT_HANG.SoLuongTon.
--   Chạy khi: INSERT, UPDATE, DELETE trên CHI_TIET_NHAP.
--   Mã lỗi: 50513.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_CHI_TIET_NHAP_RB11_CapNhatTonKho
ON dbo.CHI_TIET_NHAP
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @BienDong TABLE (MaMatHang INT PRIMARY KEY, SoLuongChenhLech BIGINT NOT NULL);
    INSERT INTO @BienDong (MaMatHang, SoLuongChenhLech)
    SELECT x.MaMatHang, SUM(x.ChenhLech)
    FROM (
        SELECT MaMatHang, CAST(SoLuongNhap AS BIGINT) AS ChenhLech FROM inserted
        UNION ALL
        SELECT MaMatHang, -CAST(SoLuongNhap AS BIGINT) FROM deleted
    ) AS x
    GROUP BY x.MaMatHang
    HAVING SUM(x.ChenhLech) <> 0;

    IF EXISTS (SELECT 1
               FROM dbo.MAT_HANG AS mh WITH (UPDLOCK, HOLDLOCK)
               JOIN @BienDong AS bd ON bd.MaMatHang = mh.MaMatHang
               WHERE CAST(mh.SoLuongTon AS BIGINT) + bd.SoLuongChenhLech < 0
                  OR CAST(mh.SoLuongTon AS BIGINT) + bd.SoLuongChenhLech > 2147483647)
        THROW 50513, N'RB11 (MAT_HANG.SoLuongTon): Thay đổi dòng nhập làm số lượng tồn của mặt hàng âm hoặc vượt giới hạn.', 1;

    UPDATE mh
    SET mh.SoLuongTon = mh.SoLuongTon + bd.SoLuongChenhLech
    FROM dbo.MAT_HANG AS mh
    JOIN @BienDong AS bd ON bd.MaMatHang = mh.MaMatHang;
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

-- ----------------------------------------------------------------------------
-- trg_HOA_DON_RB12_DieuKienLap
--   RB12: chỉ lập hóa đơn cho phiên đã kết thúc (có giờ kết thúc, có đoạn, mọi đoạn đã đóng);
--         người lập có chức vụ Thu ngân hoặc Quản lý.
--   Chạy khi: INSERT, UPDATE trên HOA_DON (người lập chỉ xét khi hóa đơn mới hoặc đổi người lập).
--   Mã lỗi: 50521, 50522.
-- ----------------------------------------------------------------------------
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

-- ----------------------------------------------------------------------------
-- trg_DOAN_SU_DUNG_BAN_RB12_ChanThemSauHoaDon, trg_DONG_GOI_MON_RB12_ChanThemSauHoaDon
--   RB12: sau khi lập hóa đơn không được thêm đoạn sử dụng bàn hay dòng gọi món vào phiên.
--   Chạy khi: INSERT trên DOAN_SU_DUNG_BAN, DONG_GOI_MON.
--   Mã lỗi: 50523, 50524.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_DOAN_SU_DUNG_BAN_RB12_ChanThemSauHoaDon
ON dbo.DOAN_SU_DUNG_BAN
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM inserted AS i JOIN dbo.HOA_DON AS hd ON hd.MaPhien = i.MaPhien)
        THROW 50523, N'RB12 (DOAN_SU_DUNG_BAN.MaPhien): Phiên đã có hóa đơn, không được thêm đoạn sử dụng bàn.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_DONG_GOI_MON_RB12_ChanThemSauHoaDon
ON dbo.DONG_GOI_MON
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM inserted AS i JOIN dbo.HOA_DON AS hd ON hd.MaPhien = i.MaPhien)
        THROW 50524, N'RB12 (DONG_GOI_MON.MaPhien): Phiên đã có hóa đơn, không được thêm dòng gọi món.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_HOA_DON_RB12_TienGioTienMon
--   RB12, RB9: tiền giờ chơi bằng tổng tiền giờ các đoạn đã làm tròn đến đồng;
--              tiền món bằng tổng thành tiền các dòng gọi món chưa hủy.
--   Chạy khi: INSERT, UPDATE trên HOA_DON.
--   Mã lỗi: 50525, 50526.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_HOA_DON_RB12_TienGioTienMon
ON dbo.HOA_DON
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               OUTER APPLY (SELECT CAST(ROUND(COALESCE(SUM(d.TienGio), 0), 0) AS DECIMAL(18,2)) AS TongTienGio
                            FROM dbo.DOAN_SU_DUNG_BAN AS d
                            WHERE d.MaPhien = i.MaPhien) AS tg
               WHERE i.TienGioChoi <> tg.TongTienGio)
        THROW 50525, N'RB12 (HOA_DON.TienGioChoi): Tiền giờ chơi phải bằng tổng tiền giờ các đoạn sử dụng bàn đã làm tròn.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               OUTER APPLY (SELECT COALESCE(SUM(gm.ThanhTien), 0) AS TongTienMon
                            FROM dbo.DONG_GOI_MON AS gm
                            WHERE gm.MaPhien = i.MaPhien AND gm.TrangThaiPhucVu <> N'Đã hủy') AS tm
               WHERE i.TienMon <> tm.TongTienMon)
        THROW 50526, N'RB12 (HOA_DON.TienMon): Tiền món phải bằng tổng thành tiền các dòng gọi món chưa hủy.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_DOAN_SU_DUNG_BAN_RB12_RB14_KhoaTienGio, trg_DONG_GOI_MON_RB12_RB14_KhoaTienMon
--   RB12: phiên đã lập hóa đơn thì không sửa, xóa dữ liệu tính tiền giờ, tiền món.
--   RB14: hóa đơn đã thanh toán thì càng không (mã riêng để báo đúng tình huống).
--   Dòng món chỉ đổi trạng thái phục vụ mà không chạm 'Đã hủy' thì không làm đổi tiền, được phép.
--   Chạy khi: UPDATE, DELETE trên DOAN_SU_DUNG_BAN, DONG_GOI_MON.
--   Mã lỗi: 50545, 50527 (tiền giờ); 50546, 50528 (tiền món).
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_DOAN_SU_DUNG_BAN_RB12_RB14_KhoaTienGio
ON dbo.DOAN_SU_DUNG_BAN
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Các phiên có đoạn bị xóa, bị đổi khóa, hoặc bị sửa cột dùng để tính tiền giờ
    DECLARE @PhienBiSua TABLE (MaPhien INT PRIMARY KEY);
    INSERT INTO @PhienBiSua (MaPhien)
    SELECT d.MaPhien
    FROM deleted AS d
    LEFT JOIN inserted AS i ON i.MaPhien = d.MaPhien AND i.SoThuTuDoan = d.SoThuTuDoan
    WHERE i.MaPhien IS NULL
       OR EXISTS (SELECT d.TienGio, d.ThoiLuong, d.DonGiaApDung, d.GioBatDauDung, d.GioKetThucDung,
                         d.MaBan, d.MaLoaiBan, d.SoThuTuKhung
                  EXCEPT
                  SELECT i.TienGio, i.ThoiLuong, i.DonGiaApDung, i.GioBatDauDung, i.GioKetThucDung,
                         i.MaBan, i.MaLoaiBan, i.SoThuTuKhung)
    UNION
    SELECT i.MaPhien
    FROM inserted AS i
    LEFT JOIN deleted AS d ON d.MaPhien = i.MaPhien AND d.SoThuTuDoan = i.SoThuTuDoan
    WHERE d.MaPhien IS NULL;

    IF EXISTS (SELECT 1
               FROM @PhienBiSua AS p
               JOIN dbo.HOA_DON AS hd ON hd.MaPhien = p.MaPhien
               WHERE hd.TrangThaiThanhToan = N'Đã thanh toán')
        THROW 50545, N'RB14 (DOAN_SU_DUNG_BAN): Phiên đã thanh toán, không được sửa hoặc xóa dữ liệu tính tiền giờ.', 1;

    IF EXISTS (SELECT 1 FROM @PhienBiSua AS p JOIN dbo.HOA_DON AS hd ON hd.MaPhien = p.MaPhien)
        THROW 50527, N'RB12 (DOAN_SU_DUNG_BAN): Phiên đã lập hóa đơn, không được sửa hoặc xóa dữ liệu tính tiền giờ.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_DONG_GOI_MON_RB12_RB14_KhoaTienMon
ON dbo.DONG_GOI_MON
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Các phiên có dòng món bị xóa, bị đổi khóa, bị sửa cột tính tiền, hoặc chuyển vào/ra trạng thái 'Đã hủy'
    DECLARE @PhienBiSua TABLE (MaPhien INT PRIMARY KEY);
    INSERT INTO @PhienBiSua (MaPhien)
    SELECT d.MaPhien
    FROM deleted AS d
    LEFT JOIN inserted AS i ON i.MaPhien = d.MaPhien AND i.SoThuTuDong = d.SoThuTuDong
    WHERE i.MaPhien IS NULL
       OR EXISTS (SELECT d.SoLuong, d.DonGiaTaiThoiDiemGoi, d.ThanhTien, d.MaMatHang,
                         CASE WHEN d.TrangThaiPhucVu = N'Đã hủy' THEN 1 ELSE 0 END
                  EXCEPT
                  SELECT i.SoLuong, i.DonGiaTaiThoiDiemGoi, i.ThanhTien, i.MaMatHang,
                         CASE WHEN i.TrangThaiPhucVu = N'Đã hủy' THEN 1 ELSE 0 END)
    UNION
    SELECT i.MaPhien
    FROM inserted AS i
    LEFT JOIN deleted AS d ON d.MaPhien = i.MaPhien AND d.SoThuTuDong = i.SoThuTuDong
    WHERE d.MaPhien IS NULL;

    IF EXISTS (SELECT 1
               FROM @PhienBiSua AS p
               JOIN dbo.HOA_DON AS hd ON hd.MaPhien = p.MaPhien
               WHERE hd.TrangThaiThanhToan = N'Đã thanh toán')
        THROW 50546, N'RB14 (DONG_GOI_MON): Hóa đơn đã thanh toán, không được sửa hoặc xóa dữ liệu tính tiền món.', 1;

    IF EXISTS (SELECT 1 FROM @PhienBiSua AS p JOIN dbo.HOA_DON AS hd ON hd.MaPhien = p.MaPhien)
        THROW 50528, N'RB12 (DONG_GOI_MON): Phiên đã lập hóa đơn, không được sửa hoặc xóa dữ liệu tính tiền món.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_HOA_DON_RB13_KhuyenMaiHieuLuc
--   RB13: khuyến mãi áp dụng phải còn hiệu lực tại ngày lập hóa đơn (NgayBatDau <= ngày lập <= NgayKetThuc).
--   Chạy khi: INSERT, UPDATE trên HOA_DON có MaKM.
--   Mã lỗi: 50531.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_HOA_DON_RB13_KhuyenMaiHieuLuc
ON dbo.HOA_DON
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.KHUYEN_MAI AS km ON km.MaKM = i.MaKM
               WHERE CAST(i.ThoiDiemLap AS DATE) < km.NgayBatDau
                  OR CAST(i.ThoiDiemLap AS DATE) > km.NgayKetThuc)
        THROW 50531, N'RB13 (HOA_DON.MaKM): Khuyến mãi không còn hiệu lực tại ngày lập hóa đơn.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_KHUYEN_MAI_RB13_KhoaThoiHan
--   RB13: đổi thời hạn khuyến mãi không được làm hóa đơn đã áp dụng nằm ngoài thời hạn mới.
--   Chạy khi: UPDATE(NgayBatDau, NgayKetThuc) trên KHUYEN_MAI.
--   Mã lỗi: 50532.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_KHUYEN_MAI_RB13_KhoaThoiHan
ON dbo.KHUYEN_MAI
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT (UPDATE(NgayBatDau) OR UPDATE(NgayKetThuc)) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS km
               JOIN dbo.HOA_DON AS hd ON hd.MaKM = km.MaKM
               WHERE CAST(hd.ThoiDiemLap AS DATE) < km.NgayBatDau
                  OR CAST(hd.ThoiDiemLap AS DATE) > km.NgayKetThuc)
        THROW 50532, N'RB13 (KHUYEN_MAI.NgayKetThuc): Thời hạn mới của khuyến mãi không còn chứa ngày lập của các hóa đơn đã áp dụng.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_HOA_DON_RB13_TienGiam
--   RB13: chỉ hội viên (đăng ký trước ngày lập hóa đơn) được giảm theo hạng; giảm theo hạng bằng phần trăm
--         của hạng nhân tiền giờ chơi, làm tròn đến đồng; có giảm khuyến mãi thì phải gắn MaKM.
--         Tổng giảm không vượt tiền giờ cộng tiền món nằm ở CHECK CK_HoaDon_Tien.
--   Chạy khi: INSERT, UPDATE các cột tính khoản giảm trên HOA_DON. Không xét lại ở lệnh UPDATE khác, vì hạng
--         của hội viên có thể đổi sau khi lập hóa đơn (RB15 nâng hạng lúc thanh toán).
--   Mã lỗi: 50533, 50534, 50535.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_HOA_DON_RB13_TienGiam
ON dbo.HOA_DON
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
       AND NOT (UPDATE(TienGiamTheoHang) OR UPDATE(TienGiamKhuyenMai) OR UPDATE(TienGioChoi)
                OR UPDATE(MaPhien) OR UPDATE(MaKM) OR UPDATE(ThoiDiemLap)) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.PHIEN_CHOI AS p     ON p.MaPhien = i.MaPhien
               LEFT JOIN dbo.HOI_VIEN AS hv ON hv.MaKH = p.MaKH
               WHERE i.TienGiamTheoHang > 0
                 AND (hv.MaKH IS NULL OR hv.NgayDangKy > i.ThoiDiemLap))
        THROW 50533, N'RB13 (HOA_DON.TienGiamTheoHang): Chỉ hội viên đã đăng ký trước ngày lập hóa đơn mới được giảm theo hạng.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.PHIEN_CHOI AS p       ON p.MaPhien = i.MaPhien
               JOIN dbo.HOI_VIEN AS hv        ON hv.MaKH = p.MaKH
               JOIN dbo.HANG_THANH_VIEN AS h  ON h.MaHang = hv.MaHang
               WHERE i.TienGiamTheoHang > 0
                 AND i.TienGiamTheoHang <> CAST(ROUND(i.TienGioChoi * h.PhanTramGiamGia / 100.0, 0) AS DECIMAL(18,2)))
        THROW 50534, N'RB13 (HOA_DON.TienGiamTheoHang): Tiền giảm theo hạng phải bằng phần trăm giảm của hạng nhân tiền giờ chơi.', 1;

    IF EXISTS (SELECT 1 FROM inserted WHERE TienGiamKhuyenMai > 0 AND MaKM IS NULL)
        THROW 50535, N'RB13 (HOA_DON.TienGiamKhuyenMai): Có tiền giảm khuyến mãi thì hóa đơn phải gắn khuyến mãi.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_GIAO_DICH_THANH_TOAN_RB14_ThanhToan
--   RB14: không thêm, sửa, xóa giao dịch của hóa đơn đã thanh toán; tổng giao dịch thành công không vượt
--         tổng phải trả. Số tiền > 0 nằm ở CHECK CK_GiaoDich_SoTien.
--   Tính: HOA_DON.TrangThaiThanhToan theo tổng đã trả (bằng tổng phải trả -> 'Đã thanh toán', > 0 -> 'Thanh toán
--         một phần', còn lại 'Chưa thanh toán'); hóa đơn trả đủ thì PHIEN_CHOI.TrangThai -> 'Đã thanh toán'.
--   Chạy khi: INSERT, UPDATE, DELETE trên GIAO_DICH_THANH_TOAN.
--   Mã lỗi: 50542, 50541.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_GIAO_DICH_THANH_TOAN_RB14_ThanhToan
ON dbo.GIAO_DICH_THANH_TOAN
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM (SELECT MaHoaDon FROM deleted UNION SELECT MaHoaDon FROM inserted) AS x
               JOIN dbo.HOA_DON AS hd ON hd.MaHoaDon = x.MaHoaDon
               WHERE hd.TrangThaiThanhToan = N'Đã thanh toán')
        THROW 50542, N'RB14 (GIAO_DICH_THANH_TOAN.MaHoaDon): Hóa đơn đã thanh toán, không được thêm, sửa hoặc xóa giao dịch.', 1;

    DECLARE @HoaDonBiAnhHuong TABLE (MaHoaDon INT PRIMARY KEY);
    INSERT INTO @HoaDonBiAnhHuong (MaHoaDon)
    SELECT MaHoaDon FROM inserted
    UNION
    SELECT MaHoaDon FROM deleted;

    IF EXISTS (SELECT 1
               FROM dbo.HOA_DON AS hd WITH (UPDLOCK, HOLDLOCK)
               JOIN @HoaDonBiAnhHuong AS a ON a.MaHoaDon = hd.MaHoaDon
               OUTER APPLY (SELECT COALESCE(SUM(gd.SoTien), 0) AS DaTra
                            FROM dbo.GIAO_DICH_THANH_TOAN AS gd
                            WHERE gd.MaHoaDon = hd.MaHoaDon AND gd.TrangThai = N'Thành công') AS tt
               WHERE tt.DaTra > hd.TongPhaiTra)
        THROW 50541, N'RB14 (GIAO_DICH_THANH_TOAN.SoTien): Tổng các giao dịch thành công vượt quá tổng phải trả của hóa đơn.', 1;

    UPDATE hd
    SET hd.TrangThaiThanhToan = CASE WHEN tt.DaTra = hd.TongPhaiTra THEN N'Đã thanh toán'
                                     WHEN tt.DaTra > 0 THEN N'Thanh toán một phần'
                                     ELSE N'Chưa thanh toán' END
    FROM dbo.HOA_DON AS hd
    JOIN @HoaDonBiAnhHuong AS a ON a.MaHoaDon = hd.MaHoaDon
    OUTER APPLY (SELECT COALESCE(SUM(gd.SoTien), 0) AS DaTra
                 FROM dbo.GIAO_DICH_THANH_TOAN AS gd
                 WHERE gd.MaHoaDon = hd.MaHoaDon AND gd.TrangThai = N'Thành công') AS tt;

    UPDATE p
    SET p.TrangThai = N'Đã thanh toán'
    FROM dbo.PHIEN_CHOI AS p
    JOIN dbo.HOA_DON AS hd      ON hd.MaPhien = p.MaPhien
    JOIN @HoaDonBiAnhHuong AS a ON a.MaHoaDon = hd.MaHoaDon
    WHERE hd.TrangThaiThanhToan = N'Đã thanh toán'
      AND p.TrangThai <> N'Đã thanh toán';
END;
GO

-- ----------------------------------------------------------------------------
-- trg_HOA_DON_RB14_KhoaHoaDonDaTra
--   RB14: hóa đơn đã thanh toán không được sửa, xóa thông tin tiền; tổng phải trả mới không nhỏ hơn số đã trả;
--         chỉ đánh dấu 'Đã thanh toán' khi tổng giao dịch thành công bằng tổng phải trả.
--   Chạy khi: INSERT, UPDATE, DELETE trên HOA_DON.
--   Mã lỗi: 50543, 50541, 50544.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_HOA_DON_RB14_KhoaHoaDonDaTra
ON dbo.HOA_DON
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM deleted AS d
               LEFT JOIN inserted AS i ON i.MaHoaDon = d.MaHoaDon
               WHERE d.TrangThaiThanhToan = N'Đã thanh toán'
                 AND (i.MaHoaDon IS NULL
                      OR EXISTS (SELECT d.TienGioChoi, d.TienMon, d.TienGiam, d.TienGiamTheoHang, d.TienGiamKhuyenMai,
                                        d.TongPhaiTra, d.MaPhien, d.MaKM, d.ThoiDiemLap, d.TrangThaiThanhToan
                                 EXCEPT
                                 SELECT i.TienGioChoi, i.TienMon, i.TienGiam, i.TienGiamTheoHang, i.TienGiamKhuyenMai,
                                        i.TongPhaiTra, i.MaPhien, i.MaKM, i.ThoiDiemLap, i.TrangThaiThanhToan)))
        THROW 50543, N'RB14 (HOA_DON): Hóa đơn đã thanh toán, không được sửa hoặc xóa thông tin tiền.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               OUTER APPLY (SELECT COALESCE(SUM(gd.SoTien), 0) AS DaTra
                            FROM dbo.GIAO_DICH_THANH_TOAN AS gd
                            WHERE gd.MaHoaDon = i.MaHoaDon AND gd.TrangThai = N'Thành công') AS tt
               WHERE tt.DaTra > i.TongPhaiTra)
        THROW 50541, N'RB14 (HOA_DON.TongPhaiTra): Tổng phải trả mới nhỏ hơn số tiền đã thanh toán thành công.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               OUTER APPLY (SELECT COALESCE(SUM(gd.SoTien), 0) AS DaTra
                            FROM dbo.GIAO_DICH_THANH_TOAN AS gd
                            WHERE gd.MaHoaDon = i.MaHoaDon AND gd.TrangThai = N'Thành công') AS tt
               WHERE i.TrangThaiThanhToan = N'Đã thanh toán' AND tt.DaTra <> i.TongPhaiTra)
        THROW 50544, N'RB14 (HOA_DON.TrangThaiThanhToan): Chưa thanh toán đủ, không được đánh dấu Đã thanh toán.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_PHIEN_CHOI_RB14_KhoaPhienDaTra
--   RB14: phiên đã thanh toán không được đổi trạng thái, giờ chơi, khách hàng; trạng thái 'Đã thanh toán'
--         của phiên phải khớp với hóa đơn đã thanh toán.
--   Chạy khi: UPDATE trên PHIEN_CHOI.
--   Mã lỗi: 50547.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_PHIEN_CHOI_RB14_KhoaPhienDaTra
ON dbo.PHIEN_CHOI
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN deleted AS d         ON d.MaPhien = i.MaPhien
               LEFT JOIN dbo.HOA_DON AS hd ON hd.MaPhien = i.MaPhien
               WHERE (d.TrangThai = N'Đã thanh toán'
                      AND (i.TrangThai <> N'Đã thanh toán'
                           OR EXISTS (SELECT d.GioBatDau, d.GioKetThuc, d.MaKH, d.TongThoiGianChoi
                                      EXCEPT
                                      SELECT i.GioBatDau, i.GioKetThuc, i.MaKH, i.TongThoiGianChoi)))
                  OR (hd.TrangThaiThanhToan = N'Đã thanh toán' AND i.TrangThai <> N'Đã thanh toán')
                  OR (i.TrangThai = N'Đã thanh toán'
                      AND (hd.MaHoaDon IS NULL OR hd.TrangThaiThanhToan <> N'Đã thanh toán')))
        THROW 50547, N'RB14 (PHIEN_CHOI.TrangThai): Phiên đã thanh toán không được sửa, và trạng thái Đã thanh toán của phiên phải khớp với hóa đơn.', 1;
END;
GO
