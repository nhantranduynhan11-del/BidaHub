-- ----------------------------------------------------------------------------
-- v_TrangThaiBanSuyRa (RB7): trạng thái suy ra của mỗi bàn.
--   Có đoạn đang diễn ra -> 'Đang chơi'; có phiếu đã xác nhận giữ -> 'Đã đặt'; còn lại -> 'Trống'.
-- ----------------------------------------------------------------------------
CREATE OR ALTER VIEW dbo.v_TrangThaiBanSuyRa
AS
SELECT b.MaBan,
       CASE
           WHEN EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS d
                        WHERE d.MaBan = b.MaBan AND d.GioKetThucDung IS NULL) THEN N'Đang chơi'
           WHEN EXISTS (SELECT 1 FROM dbo.GIU_BAN AS g
                        JOIN dbo.PHIEU_DAT_BAN AS pd ON pd.MaDatBan = g.MaDatBan
                        WHERE g.MaBan = b.MaBan AND pd.TrangThai = N'Đã xác nhận') THEN N'Đã đặt'
           ELSE N'Trống'
       END AS TrangThaiSuyRa
FROM dbo.BAN AS b;
GO

-- ----------------------------------------------------------------------------
-- trg_DOAN_SU_DUNG_BAN_RB7_KiemTraDoan
--   RB7: không mở đoạn trên bàn bảo trì hoặc ngưng sử dụng; đoạn nằm trong thời gian của phiên;
--        các đoạn cùng phiên không chồng giờ; một bàn không thuộc hai đoạn chồng giờ.
--   Chạy khi: INSERT, UPDATE trên DOAN_SU_DUNG_BAN (đoạn đang diễn ra coi như kết thúc ở 9999-12-31).
--   Mã lỗi: 50471, 50472, 50473, 50474.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_DOAN_SU_DUNG_BAN_RB7_KiemTraDoan
ON dbo.DOAN_SU_DUNG_BAN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d ON d.MaPhien = i.MaPhien AND d.SoThuTuDoan = i.SoThuTuDoan
               JOIN dbo.BAN AS b      ON b.MaBan = i.MaBan
               WHERE d.MaPhien IS NULL
                 AND b.TrangThai IN (N'Đang bảo trì', N'Ngưng sử dụng'))
        THROW 50471, N'RB7 (DOAN_SU_DUNG_BAN.MaBan): Không được mở đoạn sử dụng trên bàn đang bảo trì hoặc ngưng sử dụng.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.PHIEN_CHOI AS p ON p.MaPhien = i.MaPhien
               WHERE i.GioBatDauDung < p.GioBatDau
                  OR (p.GioKetThuc IS NOT NULL
                      AND (i.GioKetThucDung IS NULL OR i.GioKetThucDung > p.GioKetThuc)))
        THROW 50472, N'RB7 (DOAN_SU_DUNG_BAN.GioBatDauDung): Đoạn sử dụng bàn phải nằm trong khoảng thời gian của phiên.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.DOAN_SU_DUNG_BAN AS o ON o.MaPhien = i.MaPhien AND o.SoThuTuDoan <> i.SoThuTuDoan
               WHERE o.GioBatDauDung < ISNULL(i.GioKetThucDung, '9999-12-31')
                 AND i.GioBatDauDung < ISNULL(o.GioKetThucDung, '9999-12-31'))
        THROW 50473, N'RB7 (DOAN_SU_DUNG_BAN.GioBatDauDung): Các đoạn sử dụng bàn của cùng một phiên không được chồng giờ nhau.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.DOAN_SU_DUNG_BAN AS o ON o.MaBan = i.MaBan
                                             AND NOT (o.MaPhien = i.MaPhien AND o.SoThuTuDoan = i.SoThuTuDoan)
               WHERE o.GioBatDauDung < ISNULL(i.GioKetThucDung, '9999-12-31')
                 AND i.GioBatDauDung < ISNULL(o.GioKetThucDung, '9999-12-31'))
        THROW 50474, N'RB7 (DOAN_SU_DUNG_BAN.MaBan): Bàn đã thuộc một đoạn sử dụng khác trong khoảng giờ này.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_DOAN_SU_DUNG_BAN_RB7_TrangThaiBan, trg_PHIEU_DAT_BAN_RB7_TrangThaiBan, trg_GIU_BAN_RB7_TrangThaiBan
--   RB7: trạng thái Trống, Đang chơi, Đã đặt của bàn do hệ thống suy ra (v_TrangThaiBanSuyRa).
--   Tính: ghi lại BAN.TrangThai cho các bàn bị ảnh hưởng đang lệch; bàn bảo trì, ngưng sử dụng giữ nguyên.
--   Chạy khi: đoạn sử dụng bàn thay đổi; phiếu đặt bàn đổi trạng thái; bàn giữ của phiếu thay đổi.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_DOAN_SU_DUNG_BAN_RB7_TrangThaiBan
ON dbo.DOAN_SU_DUNG_BAN
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE b
    SET b.TrangThai = v.TrangThaiSuyRa
    FROM dbo.BAN AS b
    JOIN dbo.v_TrangThaiBanSuyRa AS v ON v.MaBan = b.MaBan
    WHERE b.MaBan IN (SELECT MaBan FROM inserted UNION SELECT MaBan FROM deleted)
      AND b.TrangThai NOT IN (N'Đang bảo trì', N'Ngưng sử dụng')
      AND b.TrangThai <> v.TrangThaiSuyRa;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_PHIEU_DAT_BAN_RB7_TrangThaiBan
ON dbo.PHIEU_DAT_BAN
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TrangThai) RETURN;

    -- Phiếu mới chưa giữ bàn nào (GIU_BAN cần phiếu có trước) nên chỉ cần xét UPDATE
    UPDATE b
    SET b.TrangThai = v.TrangThaiSuyRa
    FROM dbo.BAN AS b
    JOIN dbo.v_TrangThaiBanSuyRa AS v ON v.MaBan = b.MaBan
    WHERE b.MaBan IN (SELECT g.MaBan FROM dbo.GIU_BAN AS g JOIN inserted AS i ON i.MaDatBan = g.MaDatBan)
      AND b.TrangThai NOT IN (N'Đang bảo trì', N'Ngưng sử dụng')
      AND b.TrangThai <> v.TrangThaiSuyRa;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_GIU_BAN_RB7_TrangThaiBan
ON dbo.GIU_BAN
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE b
    SET b.TrangThai = v.TrangThaiSuyRa
    FROM dbo.BAN AS b
    JOIN dbo.v_TrangThaiBanSuyRa AS v ON v.MaBan = b.MaBan
    WHERE b.MaBan IN (SELECT MaBan FROM inserted UNION SELECT MaBan FROM deleted)
      AND b.TrangThai NOT IN (N'Đang bảo trì', N'Ngưng sử dụng')
      AND b.TrangThai <> v.TrangThaiSuyRa;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_BAN_RB7_ChanSuaTayTrangThai
--   RB7: không sửa tay trạng thái Trống, Đang chơi, Đã đặt; giá trị ghi vào phải bằng trạng thái suy ra.
--        Bảo trì, ngưng sử dụng vẫn đặt được (chỉ quản lý được đặt: ứng dụng kiểm tra theo vai trò đăng nhập).
--   Chạy khi: INSERT, UPDATE(TrangThai) trên BAN.
--   Mã lỗi: 50476.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_BAN_RB7_ChanSuaTayTrangThai
ON dbo.BAN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TrangThai) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d            ON d.MaBan = i.MaBan
               JOIN dbo.v_TrangThaiBanSuyRa AS v ON v.MaBan = i.MaBan
               WHERE (d.MaBan IS NULL OR d.TrangThai <> i.TrangThai)
                 AND i.TrangThai IN (N'Trống', N'Đang chơi', N'Đã đặt')
                 AND i.TrangThai <> v.TrangThaiSuyRa)
        THROW 50476, N'RB7 (BAN.TrangThai): Trạng thái Trống, Đang chơi, Đã đặt do hệ thống suy ra từ đoạn sử dụng bàn và phiếu đặt bàn, không được sửa tay.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_PHIEN_CHOI_RB7_ThoiGianPhien
--   RB7: sửa giờ bắt đầu, giờ kết thúc của phiên không được làm đoạn nào nằm ngoài thời gian của phiên.
--   Chạy khi: UPDATE(GioBatDau, GioKetThuc) trên PHIEN_CHOI.
--   Mã lỗi: 50475.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_PHIEN_CHOI_RB7_ThoiGianPhien
ON dbo.PHIEN_CHOI
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT (UPDATE(GioBatDau) OR UPDATE(GioKetThuc)) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS p
               JOIN deleted AS d              ON d.MaPhien = p.MaPhien
               JOIN dbo.DOAN_SU_DUNG_BAN AS o ON o.MaPhien = p.MaPhien
               WHERE (p.GioBatDau <> d.GioBatDau
                      OR ISNULL(p.GioKetThuc, '9999-12-31') <> ISNULL(d.GioKetThuc, '9999-12-31'))
                 AND (o.GioBatDauDung < p.GioBatDau
                      OR (p.GioKetThuc IS NOT NULL AND o.GioKetThucDung > p.GioKetThuc)))
        THROW 50475, N'RB7 (PHIEN_CHOI.GioBatDau): Giờ mới của phiên làm có đoạn sử dụng bàn nằm ngoài khoảng thời gian của phiên.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_DOAN_SU_DUNG_BAN_RB8_KhungGia
--   RB8: khung giá của đoạn thuộc đúng loại bàn, chứa thời điểm bắt đầu đoạn và đúng loại ngày
--        ('Ngày thường' Thứ Hai - Thứ Sáu, 'Cuối tuần' Thứ Bảy, Chủ nhật; 'Ngày lễ' không kiểm tra vì
--        CSDL không có lịch lễ); đoạn không đi qua thời điểm đổi khung giá.
--   Chạy khi: INSERT, UPDATE trên DOAN_SU_DUNG_BAN.
--   Mã lỗi: 50481, 50482, 50483.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_DOAN_SU_DUNG_BAN_RB8_KhungGia
ON dbo.DOAN_SU_DUNG_BAN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d ON d.MaPhien = i.MaPhien AND d.SoThuTuDoan = i.SoThuTuDoan
               JOIN dbo.BAN AS b      ON b.MaBan = i.MaBan
               WHERE d.MaPhien IS NULL AND b.MaLoaiBan <> i.MaLoaiBan)
        THROW 50481, N'RB8 (DOAN_SU_DUNG_BAN.MaLoaiBan): Khung giá của đoạn phải thuộc đúng loại của bàn được sử dụng.', 1;

    -- 1900-01-01 là Thứ Hai: ThuTrongTuan 0-4 là Thứ Hai - Thứ Sáu, 5-6 là Thứ Bảy, Chủ nhật (không phụ thuộc DATEFIRST)
    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d   ON d.MaPhien = i.MaPhien AND d.SoThuTuDoan = i.SoThuTuDoan
               JOIN dbo.KHUNG_GIA AS k  ON k.MaLoaiBan = i.MaLoaiBan AND k.SoThuTuKhung = i.SoThuTuKhung
               CROSS APPLY (SELECT DATEDIFF(DAY, '19000101', CAST(i.GioBatDauDung AS DATE)) % 7 AS ThuTrongTuan) AS t
               WHERE d.MaPhien IS NULL
                 AND (CAST(i.GioBatDauDung AS TIME(0)) < k.GioBatDau
                      OR CAST(i.GioBatDauDung AS TIME(0)) >= k.GioKetThuc
                      OR (k.LoaiNgayApDung = N'Ngày thường' AND t.ThuTrongTuan >= 5)
                      OR (k.LoaiNgayApDung = N'Cuối tuần' AND t.ThuTrongTuan < 5)))
        THROW 50482, N'RB8 (DOAN_SU_DUNG_BAN.SoThuTuKhung): Khung giá phải chứa thời điểm bắt đầu đoạn và đúng loại ngày áp dụng.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.KHUNG_GIA AS k ON k.MaLoaiBan = i.MaLoaiBan AND k.SoThuTuKhung = i.SoThuTuKhung
               WHERE i.GioKetThucDung IS NOT NULL
                 AND (CAST(i.GioKetThucDung AS DATE) <> CAST(i.GioBatDauDung AS DATE)
                      OR CAST(i.GioKetThucDung AS TIME(0)) > k.GioKetThuc))
        THROW 50483, N'RB8 (DOAN_SU_DUNG_BAN.GioKetThucDung): Đoạn không được đi qua thời điểm đổi khung giá; hãy kết thúc đoạn và mở đoạn mới.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_DOAN_SU_DUNG_BAN_RB8_ChotDonGia
--   RB8: đơn giá áp dụng của đoạn mới bằng đơn giá khung giá; đoạn đã ghi chỉ được cập nhật GioKetThucDung
--        (chuyển bàn hoặc đổi khung thì kết thúc đoạn cũ, mở đoạn mới).
--   Chạy khi: INSERT, UPDATE trên DOAN_SU_DUNG_BAN.
--   Mã lỗi: 50484, 50485.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_DOAN_SU_DUNG_BAN_RB8_ChotDonGia
ON dbo.DOAN_SU_DUNG_BAN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Dòng cũ biến mất (đổi khóa) hoặc đổi cột khác ngoài GioKetThucDung
    IF EXISTS (SELECT 1
               FROM deleted AS d
               LEFT JOIN inserted AS i ON i.MaPhien = d.MaPhien AND i.SoThuTuDoan = d.SoThuTuDoan
               WHERE i.MaPhien IS NULL
                  OR EXISTS (SELECT d.GioBatDauDung, d.DonGiaApDung, d.MaBan, d.MaLoaiBan, d.SoThuTuKhung
                             EXCEPT
                             SELECT i.GioBatDauDung, i.DonGiaApDung, i.MaBan, i.MaLoaiBan, i.SoThuTuKhung))
        THROW 50485, N'RB8 (DOAN_SU_DUNG_BAN.DonGiaApDung): Đoạn đã ghi chỉ được cập nhật giờ kết thúc; đơn giá áp dụng đã được chốt.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN deleted AS d  ON d.MaPhien = i.MaPhien AND d.SoThuTuDoan = i.SoThuTuDoan
               JOIN dbo.KHUNG_GIA AS k ON k.MaLoaiBan = i.MaLoaiBan AND k.SoThuTuKhung = i.SoThuTuKhung
               WHERE d.MaPhien IS NULL AND i.DonGiaApDung <> k.DonGiaMoiGio)
        THROW 50484, N'RB8 (DOAN_SU_DUNG_BAN.DonGiaApDung): Đơn giá áp dụng phải bằng đơn giá mỗi giờ của khung giá.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_PHIEN_CHOI_RB8_PhuKinPhien, trg_DOAN_SU_DUNG_BAN_RB8_PhuKinPhien
--   RB8: phiên đã kết thúc có ít nhất một đoạn, mọi đoạn đã đóng, và các đoạn phủ kín thời gian phiên:
--        có đoạn bắt đầu đúng GioBatDau, có đoạn kết thúc đúng GioKetThuc, mọi đoạn khác nối liền đoạn trước.
--   Chạy khi: phiên vừa có giờ kết thúc hoặc đổi giờ; đoạn của phiên đã kết thúc bị thêm, sửa, xóa.
--   Mã lỗi: 50486, 50487.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_PHIEN_CHOI_RB8_PhuKinPhien
ON dbo.PHIEN_CHOI
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @PhienKetThuc TABLE (MaPhien INT PRIMARY KEY, GioBatDau DATETIME2(0), GioKetThuc DATETIME2(0));
    INSERT INTO @PhienKetThuc (MaPhien, GioBatDau, GioKetThuc)
    SELECT p.MaPhien, p.GioBatDau, p.GioKetThuc
    FROM inserted AS p
    LEFT JOIN deleted AS d ON d.MaPhien = p.MaPhien
    WHERE p.GioKetThuc IS NOT NULL
      AND (d.MaPhien IS NULL OR d.GioKetThuc IS NULL
           OR d.GioKetThuc <> p.GioKetThuc OR d.GioBatDau <> p.GioBatDau);

    IF EXISTS (SELECT 1
               FROM @PhienKetThuc AS p
               WHERE NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS o WHERE o.MaPhien = p.MaPhien)
                  OR EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS o
                             WHERE o.MaPhien = p.MaPhien AND o.GioKetThucDung IS NULL))
        THROW 50486, N'RB8 (PHIEN_CHOI.GioKetThuc): Phiên kết thúc phải có ít nhất một đoạn sử dụng bàn và mọi đoạn đã đóng.', 1;

    IF EXISTS (SELECT 1
               FROM @PhienKetThuc AS p
               WHERE NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS o
                                 WHERE o.MaPhien = p.MaPhien AND o.GioBatDauDung = p.GioBatDau)
                  OR NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS o
                                 WHERE o.MaPhien = p.MaPhien AND o.GioKetThucDung = p.GioKetThuc)
                  OR EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS s
                             WHERE s.MaPhien = p.MaPhien AND s.GioBatDauDung <> p.GioBatDau
                               AND NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS t
                                               WHERE t.MaPhien = s.MaPhien AND t.GioKetThucDung = s.GioBatDauDung)))
        THROW 50487, N'RB8 (PHIEN_CHOI.GioKetThuc): Các đoạn sử dụng bàn phải phủ kín toàn bộ thời gian của phiên.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_DOAN_SU_DUNG_BAN_RB8_PhuKinPhien
ON dbo.DOAN_SU_DUNG_BAN
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @PhienKetThuc TABLE (MaPhien INT PRIMARY KEY, GioBatDau DATETIME2(0), GioKetThuc DATETIME2(0));
    INSERT INTO @PhienKetThuc (MaPhien, GioBatDau, GioKetThuc)
    SELECT p.MaPhien, p.GioBatDau, p.GioKetThuc
    FROM dbo.PHIEN_CHOI AS p
    WHERE p.GioKetThuc IS NOT NULL
      AND p.MaPhien IN (SELECT MaPhien FROM inserted UNION SELECT MaPhien FROM deleted);

    IF EXISTS (SELECT 1
               FROM @PhienKetThuc AS p
               WHERE NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS o WHERE o.MaPhien = p.MaPhien)
                  OR EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS o
                             WHERE o.MaPhien = p.MaPhien AND o.GioKetThucDung IS NULL))
        THROW 50486, N'RB8 (DOAN_SU_DUNG_BAN.GioKetThucDung): Phiên kết thúc phải có ít nhất một đoạn sử dụng bàn và mọi đoạn đã đóng.', 1;

    IF EXISTS (SELECT 1
               FROM @PhienKetThuc AS p
               WHERE NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS o
                                 WHERE o.MaPhien = p.MaPhien AND o.GioBatDauDung = p.GioBatDau)
                  OR NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS o
                                 WHERE o.MaPhien = p.MaPhien AND o.GioKetThucDung = p.GioKetThuc)
                  OR EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS s
                             WHERE s.MaPhien = p.MaPhien AND s.GioBatDauDung <> p.GioBatDau
                               AND NOT EXISTS (SELECT 1 FROM dbo.DOAN_SU_DUNG_BAN AS t
                                               WHERE t.MaPhien = s.MaPhien AND t.GioKetThucDung = s.GioBatDauDung)))
        THROW 50487, N'RB8 (DOAN_SU_DUNG_BAN.GioBatDauDung): Các đoạn sử dụng bàn phải phủ kín toàn bộ thời gian của phiên.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_DONG_GOI_MON_RB10_KiemTraGoiMon
--   RB10: dòng mới gọi mặt hàng đang bán, trong phiên đang chơi (không trước giờ bắt đầu phiên),
--         đơn giá bằng đơn giá niêm yết (RB8: chốt giá khi gọi), không ở trạng thái 'Đã hủy'.
--   Chạy khi: INSERT trên DONG_GOI_MON.
--   Mã lỗi: 50401, 50402, 50403, 50404.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_DONG_GOI_MON_RB10_KiemTraGoiMon
ON dbo.DONG_GOI_MON
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.MAT_HANG AS mh ON mh.MaMatHang = i.MaMatHang
               WHERE mh.TrangThaiKinhDoanh <> N'Đang bán')
        THROW 50401, N'RB10 (DONG_GOI_MON.MaMatHang): Chỉ được gọi mặt hàng đang bán.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.PHIEN_CHOI AS p ON p.MaPhien = i.MaPhien
               WHERE p.TrangThai <> N'Đang chơi' OR i.ThoiDiemGoi < p.GioBatDau)
        THROW 50402, N'RB10 (DONG_GOI_MON.MaPhien): Chỉ được ghi dòng gọi món trong phiên đang chơi.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.MAT_HANG AS mh ON mh.MaMatHang = i.MaMatHang
               WHERE i.DonGiaTaiThoiDiemGoi <> mh.DonGiaNiemYet)
        THROW 50403, N'RB10 (DONG_GOI_MON.DonGiaTaiThoiDiemGoi): Đơn giá tại thời điểm gọi phải bằng đơn giá niêm yết của mặt hàng.', 1;

    IF EXISTS (SELECT 1 FROM inserted WHERE TrangThaiPhucVu = N'Đã hủy')
        THROW 50404, N'RB10 (DONG_GOI_MON.TrangThaiPhucVu): Dòng gọi món mới không được ở trạng thái Đã hủy.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_DONG_GOI_MON_RB10_KhoaDongDaGhi
--   RB10: không xóa dòng gọi món (giữ lịch sử bán); dòng đã ghi chỉ đổi trạng thái phục vụ và ghi chú;
--         chỉ dòng 'Chờ chế biến' mới chuyển sang 'Đã phục vụ' hoặc 'Đã hủy'.
--   Chạy khi: UPDATE, DELETE trên DONG_GOI_MON.
--   Mã lỗi: 50405, 50406, 50407.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_DONG_GOI_MON_RB10_KhoaDongDaGhi
ON dbo.DONG_GOI_MON
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Lệnh DELETE: deleted có dòng, inserted rỗng. Phải xét cả deleted, vì UPDATE hoặc DELETE
    -- không khớp dòng nào cũng gọi trigger với hai bảng đều rỗng.
    IF EXISTS (SELECT 1 FROM deleted) AND NOT EXISTS (SELECT 1 FROM inserted)
        THROW 50405, N'RB10 (DONG_GOI_MON): Không được xóa dòng gọi món; chỉ được hủy khi còn chờ chế biến.', 1;

    IF EXISTS (SELECT 1
               FROM deleted AS d
               LEFT JOIN inserted AS i ON i.MaPhien = d.MaPhien AND i.SoThuTuDong = d.SoThuTuDong
               WHERE i.MaPhien IS NULL
                  OR EXISTS (SELECT d.ThoiDiemGoi, d.SoLuong, d.DonGiaTaiThoiDiemGoi, d.MaMatHang, d.MaNVGhiNhan
                             EXCEPT
                             SELECT i.ThoiDiemGoi, i.SoLuong, i.DonGiaTaiThoiDiemGoi, i.MaMatHang, i.MaNVGhiNhan))
        THROW 50406, N'RB10 (DONG_GOI_MON): Dòng gọi món đã ghi chỉ được đổi trạng thái phục vụ và ghi chú.', 1;

    IF EXISTS (SELECT 1
               FROM deleted AS d
               JOIN inserted AS i ON i.MaPhien = d.MaPhien AND i.SoThuTuDong = d.SoThuTuDong
               WHERE i.TrangThaiPhucVu <> d.TrangThaiPhucVu AND d.TrangThaiPhucVu <> N'Chờ chế biến')
        THROW 50407, N'RB10 (DONG_GOI_MON.TrangThaiPhucVu): Chỉ dòng đang chờ chế biến mới được chuyển sang Đã phục vụ hoặc Đã hủy.', 1;
END;
GO

-- ----------------------------------------------------------------------------
-- trg_DONG_GOI_MON_RB10_CapNhatTonKho
--   RB10: gọi món làm giảm số lượng tồn đúng bằng số lượng gọi, không được xuống dưới 0;
--         hủy dòng đang chờ chế biến thì hoàn lại kho.
--   Tính: MAT_HANG.SoLuongTon.
--   Chạy khi: INSERT, UPDATE trên DONG_GOI_MON.
--   Mã lỗi: 50408.
-- ----------------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_DONG_GOI_MON_RB10_CapNhatTonKho
ON dbo.DONG_GOI_MON
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @BienDong TABLE (MaMatHang INT PRIMARY KEY, SoLuongChenhLech INT NOT NULL);
    INSERT INTO @BienDong (MaMatHang, SoLuongChenhLech)
    SELECT x.MaMatHang, SUM(x.ChenhLech)
    FROM (
        SELECT i.MaMatHang, -i.SoLuong AS ChenhLech             -- dòng mới: trừ kho
        FROM inserted AS i
        LEFT JOIN deleted AS d ON d.MaPhien = i.MaPhien AND d.SoThuTuDong = i.SoThuTuDong
        WHERE d.MaPhien IS NULL AND i.TrangThaiPhucVu <> N'Đã hủy'
        UNION ALL
        SELECT i.MaMatHang, i.SoLuong                           -- dòng chuyển sang 'Đã hủy': hoàn kho
        FROM inserted AS i
        JOIN deleted AS d ON d.MaPhien = i.MaPhien AND d.SoThuTuDong = i.SoThuTuDong
        WHERE d.TrangThaiPhucVu = N'Chờ chế biến' AND i.TrangThaiPhucVu = N'Đã hủy'
    ) AS x
    GROUP BY x.MaMatHang
    HAVING SUM(x.ChenhLech) <> 0;

    IF EXISTS (SELECT 1
               FROM dbo.MAT_HANG AS mh WITH (UPDLOCK, HOLDLOCK)
               JOIN @BienDong AS bd ON bd.MaMatHang = mh.MaMatHang
               WHERE mh.SoLuongTon + bd.SoLuongChenhLech < 0)
        THROW 50408, N'RB10 (MAT_HANG.SoLuongTon): Số lượng tồn của mặt hàng không đủ cho dòng gọi món.', 1;

    UPDATE mh
    SET mh.SoLuongTon = mh.SoLuongTon + bd.SoLuongChenhLech
    FROM dbo.MAT_HANG AS mh
    JOIN @BienDong AS bd ON bd.MaMatHang = mh.MaMatHang;
END;
GO
