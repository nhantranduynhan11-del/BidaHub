-- 1. NHA_CUNG_CAP (MaNCC 1-5):
--    1: Công ty Thiết bị Bida An Phát
--    2: Công ty Đồ uống Minh Long
--    3: Nhà cung cấp Thực phẩm Hưng Thịnh
--    4: Công ty Phụ kiện Bida Hoàng Gia
--    5: Công ty Thương mại Đại Phát

-- 2. KHUYEN_MAI (MaKM 1-5):
--    1: Ưu đãi cuối tuần - Giảm theo phần trăm
--    2: Khuyến mãi giờ vàng - Giảm theo số tiền
--    3: Tri ân khách hàng - Giảm theo phần trăm
--    4: Ưu đãi đặc biệt - Giảm theo số tiền
--    5: Khuyến mãi đã hết hạn - Dùng kiểm thử RB13
--    Thời gian khuyến mãi được bố trí quanh giai đoạn 19/10/2025 - 25/10/2025, phù hợp dữ liệu PHIEN_CHOI của Dũng.

-- 3. PHIEU_NHAP (MaPhieuNhap 1-5):
--    1: Nhập hàng từ nhà cung cấp 1
--    2: Nhập hàng từ nhà cung cấp 2
--    3: Nhập hàng từ nhà cung cấp 3
--    4: Nhập hàng từ nhà cung cấp 4
--    5: Nhập hàng từ nhà cung cấp 5

-- 4. CHI_TIET_NHAP:
--    Khóa chính ghép (MaPhieuNhap, MaMatHang)
--    MaPhieuNhap 1-5: liên kết PHIEU_NHAP của Khang.
--    MaMatHang 1-14 : liên kết MAT_HANG của Dũng.
--    Mỗi phiếu nhập dự kiến có 2 mặt hàng khác nhau.
--    Mỗi chi tiết gồm:
--       - SoLuongNhap > 0
--       - DonGiaNhap  > 0
--    Thành tiền từng dòng = SoLuongNhap * DonGiaNhap.
--    Tổng tiền phiếu nhập = tổng thành tiền các chi tiết.
--    Dữ liệu phục vụ kiểm thử:
--       - Cập nhật số lượng tồn kho khi nhập hàng
--       - Tính tổng tiền phiếu nhập

-- 5. HOA_DON (MaHoaDon 1-6): mỗi phiên 'Đã thanh toán' của Dũng (MaPhien 1-6) có đúng một hóa đơn.
--    Phiên 7, 8 ('Đã kết thúc') và 9, 10 ('Đang chơi') chưa có hóa đơn, dành cho demo RB12.
--    Tiền giờ và tiền món lấy đúng từ DOAN_SU_DUNG_BAN và DONG_GOI_MON của Dũng; nhân viên lập: MaNV 3, 4 (Thu ngân).
-- 6. GIAO_DICH_THANH_TOAN (MaGD 1-9): hóa đơn 2 và 6 trả hai lần, hóa đơn 4 có một giao dịch thất bại
--    (không tính vào số đã trả). Phương thức: 'Tiền mặt', 'Chuyển khoản/QR', 'Ví điện tử'.

-- BANG 1: NHA_CUNG_CAP (5 nhà cung cấp: MaNCC: 1-5)
INSERT INTO dbo.NHA_CUNG_CAP
    (TenNhaCungCap, DiaChi, SoDienThoai, Email)
VALUES
    (N'Công ty Thiết bị Bida An Phát', N'TP. Hồ Chí Minh', N'02838111001', N'anphat@example.com'), -- MaNCC 1: Công ty Thiết bị Bida An Phát

    (N'Công ty Đồ uống Minh Long', N'Đồng Nai', N'02513822002', N'minhlong@example.com'), -- MaNCC 2: Công ty Đồ uống Minh Long

    (N'Nhà cung cấp Thực phẩm Hưng Thịnh', N'Bình Dương', N'02743833003', N'hungthinh@example.com'), -- MaNCC 3: Nhà cung cấp Thực phẩm Hưng Thịnh

    (N'Công ty Phụ kiện Bida Hoàng Gia', N'Hà Nội', N'02437844004', N'hoanggia@example.com'), -- MaNCC 4: Công ty Phụ kiện Bida Hoàng Gia

    (N'Công ty Thương mại Đại Phát', N'Đà Nẵng', N'02363855005', N'daiphat@example.com'); -- MaNCC 5: Công ty Thương mại Đại Phát

GO

-- BANG 2: KHUYEN_MAI( 5 mã khuyến mãi: MaKM: 1-5)
INSERT INTO dbo.KHUYEN_MAI
    (TenChuongTrinh, HinhThucGiam, GiaTriGiam, NgayBatDau, NgayKetThuc)
VALUES
    (N'Ưu đãi cuối tuần', N'Phần trăm', 10.00, '2025-10-19', '2025-10-26'), -- MaKM 1: Ưu đãi cuối tuần: giảm 10%

    (N'Khuyến mãi giờ vàng', N'Số tiền', 20000.00, '2025-10-19', '2025-10-22'), -- MaKM 2: Khuyến mãi giờ vàng: giảm 20.000 đồng

    (N'Tri ân khách hàng', N'Phần trăm', 5.00, '2025-10-20', '2025-10-31'), -- MaKM 3: Tri ân khách hàng: giảm 5%

    (N'Ưu đãi đặc biệt', N'Số tiền', 30000.00, '2025-10-23', '2025-10-26'), -- MaKM 4: Ưu đãi đặc biệt: giảm 30.000 đồng

    (N'Khuyến mãi đã hết hạn', N'Phần trăm', 15.00, '2025-10-01', '2025-10-18'); -- MaKM 5: Khuyến mãi đã hết hạn: giảm 15%
GO

-- BANG 3: PHIEU_NHAP( MaPhieuNhap 1-5)
-- MaNCC 1-5; MaNVlap NHAN_VIEN của Nhân
DECLARE @MaNVLap INT = 7;

INSERT INTO dbo.PHIEU_NHAP
    (NgayNhap, GhiChu, MaNCC, MaNVLap)
VALUES
    ('2025-10-15', N'Nhập phụ kiện và thiết bị bida đợt đầu', 1, @MaNVLap), -- MaPhieuNhap 1: Nhập phụ kiện bida từ NCC 1, ngày 15/10/2025.

    ('2025-10-17', N'Nhập nước giải khát phục vụ khách hàng', 2, @MaNVLap), -- MaPhieuNhap 2: Nhập đồ uống từ NCC 2, ngày 17/10/2025.

    ('2025-10-19',N'Nhập thực phẩm và đồ ăn nhẹ', 3, @MaNVLap), -- MaPhieuNhap 3: Nhập thực phẩm từ NCC 3, ngày 19/10/2025.

    ('2025-10-21', N'Nhập bổ sung phụ kiện bida', 4, @MaNVLap), -- MaPhieuNhap 4: Nhập phụ kiện bida từ NCC 4, ngày 21/10/2025.

    ('2025-10-23', N'Nhập bổ sung hàng hóa cho câu lạc bộ', 5, @MaNVLap); -- MaPhieuNhap 5: Nhập hàng bổ sung từ NCC 5, ngày 23/10/2025.

GO

-- BANG 4: CHI_TIET_NHAP( MaPhieuNhap MaMatHang)
--    MaPhieuNhap: PHIEU_NHAP của Khang (5 phiếu); MaMatHang: MAT_HANG của Dũng (MaMatHang 1-14)
-- Tìm mã phiếu nhập thực tế theo NCC và ngày nhập.
DECLARE @P1 INT, @P2 INT, @P3 INT, @P4 INT, @P5 INT;

SELECT @P1 = MaPhieuNhap FROM dbo.PHIEU_NHAP
WHERE MaNCC = 1 AND NgayNhap = '2025-10-15'; -- Phiếu 1 (NCC 1): MaMatHang 1, 2

SELECT @P2 = MaPhieuNhap FROM dbo.PHIEU_NHAP
WHERE MaNCC = 2 AND NgayNhap = '2025-10-17'; -- Phiếu 2 (NCC 2): MaMatHang 3, 4

SELECT @P3 = MaPhieuNhap FROM dbo.PHIEU_NHAP
WHERE MaNCC = 3 AND NgayNhap = '2025-10-19'; -- Phiếu 3 (NCC 3): MaMatHang 5, 6

SELECT @P4 = MaPhieuNhap FROM dbo.PHIEU_NHAP
WHERE MaNCC = 4 AND NgayNhap = '2025-10-21'; -- Phiếu 4 (NCC 4): MaMatHang 7, 8

SELECT @P5 = MaPhieuNhap FROM dbo.PHIEU_NHAP
WHERE MaNCC = 5 AND NgayNhap = '2025-10-23'; -- Phiếu 5 (NCC 5): MaMatHang 11, 10

IF @P1 IS NULL OR @P2 IS NULL OR @P3 IS NULL
   OR @P4 IS NULL OR @P5 IS NULL
BEGIN
    THROW 50590, N'Không tìm thấy đủ 5 phiếu nhập của Khang.', 1;
END;

IF (SELECT COUNT(*) FROM dbo.MAT_HANG
    WHERE MaMatHang BETWEEN 1 AND 11) <> 11
BEGIN
    THROW 50591, N'Không tìm thấy đủ mặt hàng có mã từ 1 đến 11.', 1;
END;

INSERT INTO dbo.CHI_TIET_NHAP
    (MaPhieuNhap, MaMatHang, SoLuongNhap, DonGiaNhap)
VALUES
    (@P1,  1, 10, 20000.00),
    (@P1,  2,  5, 50000.00),

    (@P2,  3, 20, 15000.00),
    (@P2,  4,  3, 18000.00),  -- Red Bull chỉ nhập 3 lon, khớp tồn 3 của Dũng (demo RB10)

    (@P3,  5, 10, 30000.00),
    (@P3,  6, 12, 25000.00),

    (@P4,  7,  8, 40000.00),
    (@P4,  8, 10, 35000.00),

    (@P5, 11, 15, 22000.00),  -- Khô gà lá chanh (Bia Sài Gòn đã ngừng bán nên không nhập)
    (@P5, 10, 10, 45000.00);
GO

-- PHIEU_NHAP.TongTien = tổng SoLuongNhap * DonGiaNhap của các chi tiết (RB11).
UPDATE pn
SET pn.TongTien = ct.Tong
FROM dbo.PHIEU_NHAP AS pn
JOIN (SELECT MaPhieuNhap, SUM(SoLuongNhap * DonGiaNhap) AS Tong
      FROM dbo.CHI_TIET_NHAP
      GROUP BY MaPhieuNhap) AS ct ON ct.MaPhieuNhap = pn.MaPhieuNhap;
GO

-- BANG 5: HOA_DON (MaHoaDon 1-6, mỗi phiên 'Đã thanh toán' của Dũng - MaPhien 1-6 - có đúng một hóa đơn)
-- MaPhien: PHIEN_CHOI của Dũng; MaNVLap: Thu ngân 3, 4 của Nhân; MaKM: KHUYEN_MAI của Khang (còn hạn tại ThoiDiemLap, RB13).
-- Số tiền khớp dữ liệu của Dũng theo RB12:
--   TienGioChoi = làm tròn tổng TienGio các đoạn của phiên; TienMon = tổng ThanhTien các dòng món chưa hủy.
--   TienGiam: KM theo phần trăm tính trên TienGioChoi, KM theo số tiền trừ thẳng; TongPhaiTra = TienGioChoi + TienMon - TienGiam.
--   TienGiam = TienGiamTheoHang + TienGiamKhuyenMai (RB13); cả 3 hóa đơn có giảm đều là giảm theo khuyến mãi.
--   DiemCong (RB15): hóa đơn đã thanh toán của hội viên = FLOOR(TongPhaiTra / 10000); khách không phải hội viên = 0.
--     Hội viên: phiên 2 (MaKH 1), phiên 3 (MaKH 2), phiên 4 (MaKH 6); MaKH 7, 8 và khách vãng lai không phải hội viên.
INSERT INTO dbo.HOA_DON
    (ThoiDiemLap, DiemCong, TrangThaiThanhToan, MaPhien, MaNVLap, MaKM, TienGioChoi, TienMon, TienGiam, TongPhaiTra,
     TienGiamTheoHang, TienGiamKhuyenMai)
VALUES
    ('2025-10-26T08:00:00', 0, N'Đã thanh toán', 1, 3, 1,    245000.00, 188000.00, 24500.00, 408500.00, 0.00, 24500.00), -- MaHoaDon 1: phiên 1, KM 10% trên tiền giờ (24.500)

    ('2025-10-26T08:30:00', 19, N'Đã thanh toán', 2, 4, 3,    135000.00,  70000.00,  6750.00, 198250.00, 0.00,  6750.00), -- MaHoaDon 2: phiên 2, KM 5% trên tiền giờ (6.750)

    ('2025-10-26T09:00:00', 67, N'Đã thanh toán', 3, 3, NULL, 490000.00, 180000.00,     0.00, 670000.00, 0.00,     0.00), -- MaHoaDon 3: phiên 3, không khuyến mãi (dòng món đã hủy không tính)

    ('2025-10-26T09:30:00', 39, N'Đã thanh toán', 4, 4, 4,    331667.00,  89000.00, 30000.00, 390667.00, 0.00, 30000.00), -- MaHoaDon 4: phiên 4, giảm cố định 30.000 (2 đoạn giờ, tiền giờ đã làm tròn)

    ('2025-10-26T10:00:00', 0, N'Đã thanh toán', 5, 3, NULL,  90000.00,  20000.00,     0.00, 110000.00, 0.00,     0.00), -- MaHoaDon 5: phiên 5, không khuyến mãi

    ('2025-10-26T10:30:00', 0, N'Đã thanh toán', 6, 4, NULL, 212500.00, 217000.00,     0.00, 429500.00, 0.00,     0.00); -- MaHoaDon 6: phiên 6, không khuyến mãi
GO

-- BANG 6: GIAO_DICH_THANH_TOAN (MaGD 1-9)
-- Tổng các giao dịch 'Thành công' của mỗi hóa đơn đúng bằng TongPhaiTra (RB14); giao dịch 'Thất bại' không được tính.
-- MaHoaDon: HOA_DON của Khang; MaNVXacNhan: Thu ngân 3, 4 của Nhân.
INSERT INTO dbo.GIAO_DICH_THANH_TOAN
    (ThoiDiemThanhToan, SoTien, PhuongThuc,
     MaThamChieu, TrangThai, MaHoaDon, MaNVXacNhan)
VALUES
    ('2025-10-26T08:05:00', 408500.00, N'Tiền mặt',        NULL,             N'Thành công', 1, 3), -- MaHoaDon 1: thanh toán đủ một lần bằng tiền mặt

    ('2025-10-26T08:35:00', 100000.00, N'Chuyển khoản/QR', N'CK20251026001', N'Thành công', 2, 4), -- MaHoaDon 2: lần 1, chuyển khoản 100.000

    ('2025-10-26T08:40:00',  98250.00, N'Tiền mặt',        NULL,             N'Thành công', 2, 4), -- MaHoaDon 2: lần 2, tiền mặt phần còn lại 98.250

    ('2025-10-26T09:05:00', 670000.00, N'Ví điện tử',      N'VDT20251026001', N'Thành công', 3, 3), -- MaHoaDon 3: thanh toán đủ bằng ví điện tử

    ('2025-10-26T09:34:00',  50000.00, N'Chuyển khoản/QR', N'CK20251026002', N'Thất bại',    4, 4), -- MaHoaDon 4: giao dịch thất bại, không tính vào số đã trả

    ('2025-10-26T09:35:00', 390667.00, N'Chuyển khoản/QR', N'CK20251026003', N'Thành công', 4, 4), -- MaHoaDon 4: thanh toán đủ sau lần thất bại

    ('2025-10-26T10:05:00', 110000.00, N'Tiền mặt',        NULL,             N'Thành công', 5, 3), -- MaHoaDon 5: thanh toán đủ bằng tiền mặt

    ('2025-10-26T10:35:00', 200000.00, N'Tiền mặt',        NULL,             N'Thành công', 6, 4), -- MaHoaDon 6: lần 1, tiền mặt 200.000

    ('2025-10-26T10:40:00', 229500.00, N'Chuyển khoản/QR', N'CK20251026004', N'Thành công', 6, 4); -- MaHoaDon 6: lần 2, chuyển khoản phần còn lại 229.500
GO

-- ############################################################################
