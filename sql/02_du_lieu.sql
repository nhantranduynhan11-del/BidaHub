USE BidaHub;
GO

INSERT INTO dbo.VAI_TRO (TenVaiTro, MoTa) VALUES
(N'Quản lý',  N'Cấu hình toàn quán, quản lý nhân sự và khuyến mãi, xem báo cáo doanh thu'),
(N'Thu ngân', N'Mở phiên, chuyển bàn, lập hóa đơn, nhận thanh toán, tiếp nhận đặt bàn'),
(N'Phục vụ',  N'Nhận món đã gọi và cập nhật trạng thái phục vụ'),
(N'Pha chế',  N'Chuẩn bị đồ uống và cập nhật trạng thái chế biến'),
(N'Thủ kho',  N'Lập phiếu nhập, theo dõi tồn kho'),
(N'Hội viên', N'Xem thực đơn và bảng giá, đặt và hủy đặt bàn, xem lịch sử phiên chơi');
GO

INSERT INTO dbo.TAI_KHOAN (TenDangNhap, MatKhau, Email, TrangThai, NgayTao)
SELECT v.ten,
       CONVERT(CHAR(64), HASHBYTES('SHA2_256', CAST(N'Bida@' + v.ten AS VARCHAR(100))), 2),
       v.email, v.trang_thai, CAST(v.ngay AS DATETIME2(0))
FROM (VALUES
    (1,  N'quanly.minh',  N'minh.nguyen@bidahub.vn',  N'Hoạt động', '2025-01-10'),
    (2,  N'quanly.huong', N'huong.le@bidahub.vn',     N'Hoạt động', '2025-01-10'),
    (3,  N'thungan.lan',  N'lan.pham@bidahub.vn',     N'Hoạt động', '2025-02-01'),
    (4,  N'thungan.hung', N'hung.tran@bidahub.vn',    N'Hoạt động', '2025-03-15'),
    (5,  N'phucvu.nam',   N'nam.vo@bidahub.vn',       N'Hoạt động', '2025-03-15'),
    (6,  N'phache.trang', N'trang.dang@bidahub.vn',   N'Hoạt động', '2025-04-01'),
    (7,  N'thukho.duc',   N'duc.bui@bidahub.vn',      N'Hoạt động', '2025-04-01'),
    (8,  N'phucvu.vy',    N'vy.ho@bidahub.vn',        N'Bị khóa',   '2025-05-20'),
    (9,  N'phucvu.tuan',  N'tuan.ngo@bidahub.vn',     N'Hoạt động', '2025-06-01'),
    (10, N'phache.mai',   N'mai.ly@bidahub.vn',       N'Hoạt động', '2025-06-15'),
    (11, N'thungan.bao',  N'bao.duong@bidahub.vn',    N'Hoạt động', '2025-09-01'),
    (12, N'tranbinh92',   N'binh.tran92@gmail.com',   N'Hoạt động', '2025-06-02'),
    (13, N'lethanh.bida', N'thanh.le@gmail.com',      N'Hoạt động', '2025-06-18'),
    (14, N'ngocanh_hv',   N'ngocanh.pham@gmail.com',  N'Hoạt động', '2025-07-05'),
    (15, N'minhkhoi99',   N'khoi.nguyen99@gmail.com', N'Hoạt động', '2025-08-12'),
    (16, N'hoangyen.hv',  N'yen.hoang@gmail.com',     N'Hoạt động', '2025-10-01')
) AS v(stt, ten, email, trang_thai, ngay)
ORDER BY v.stt;
GO

INSERT INTO dbo.DUOC_CAP (MaTK, MaVaiTro, NgayCap) VALUES
(1, 1, '2025-01-10'), (1, 2, '2025-01-10'),
(2, 1, '2025-01-10'),
(3, 2, '2025-02-01'),
(4, 2, '2025-03-15'),
(5, 3, '2025-03-15'),
(6, 4, '2025-04-01'),
(7, 5, '2025-04-01'),
(8, 3, '2025-05-20'),
(9, 3, '2025-06-01'),
(10, 4, '2025-06-15'),
(11, 2, '2025-09-01'),
(12, 6, '2025-06-02'),
(13, 6, '2025-06-18'),
(14, 6, '2025-07-05'),
(15, 6, '2025-08-12'),
(16, 6, '2025-10-01');
GO

INSERT INTO dbo.NHAN_VIEN
    (Ho, TenDem, Ten, NgaySinh, GioiTinh, SoNha, Duong, PhuongXa, QuanHuyen, TinhThanhPho,
     SoDienThoai, ChucVu, NgayVaoLam, TinhTrangLamViec, MaNVGiamSat, MaTK) VALUES
(N'Nguyễn', N'Văn',   N'Minh',  '1985-03-12', N'Nam', N'12',  N'Nguyễn Trãi',          N'Phường 2',  N'Quận 5',          N'TP. Hồ Chí Minh', '0901000001', N'Quản lý',  '2025-01-10', N'Đang làm', NULL, 1),
(N'Lê',     N'Thị',   N'Hương', '1990-07-25', N'Nữ',  N'45',  N'Lê Hồng Phong',        N'Phường 4',  N'Quận 10',         N'TP. Hồ Chí Minh', '0901000002', N'Quản lý',  '2025-01-10', N'Đang làm', 1,    2),
(N'Phạm',   N'Thị',   N'Lan',   '1998-11-02', N'Nữ',  N'8',   N'Cách Mạng Tháng Tám',  N'Phường 5',  N'Quận 3',          N'TP. Hồ Chí Minh', '0901000003', N'Thu ngân', '2025-02-01', N'Đang làm', 1,    3),
(N'Trần',   N'Quốc',  N'Hùng',  '2003-05-19', N'Nam', N'101', N'Võ Văn Tần',           N'Phường 6',  N'Quận 3',          N'TP. Hồ Chí Minh', '0901000004', N'Thu ngân', '2025-03-15', N'Đang làm', 2,    4),
(N'Võ',     N'Hoàng', N'Nam',   '2004-09-30', N'Nam', N'33',  N'Trần Hưng Đạo',        N'Phường 1',  N'Quận 5',          N'TP. Hồ Chí Minh', '0901000005', N'Phục vụ',  '2025-03-15', N'Đang làm', 2,    5),
(N'Đặng',   N'Thu',   N'Trang', '1996-01-14', N'Nữ',  N'27',  N'Hoàng Văn Thụ',        N'Phường 9',  N'Quận Phú Nhuận',  N'TP. Hồ Chí Minh', '0901000006', N'Pha chế',  '2025-04-01', N'Đang làm', 1,    6),
(N'Bùi',    N'Anh',   N'Đức',   '1992-12-08', N'Nam', N'66',  N'Nguyễn Thị Minh Khai', N'Phường 6',  N'Quận 3',          N'TP. Hồ Chí Minh', '0901000007', N'Thủ kho',  '2025-04-01', N'Đang làm', 2,    7),
(N'Hồ',     NULL,     N'Vy',    '2005-02-17', N'Nữ',  N'5',   N'Lý Thường Kiệt',       N'Phường 7',  N'Quận 10',         N'TP. Hồ Chí Minh', '0901000008', N'Phục vụ',  '2025-05-20', N'Đã nghỉ',  2,    8),
(N'Ngô',    N'Minh',  N'Tuấn',  '1999-06-21', N'Nam', N'19',  N'Điện Biên Phủ',        N'Phường 15', N'Quận Bình Thạnh', N'TP. Hồ Chí Minh', '0901000009', N'Phục vụ',  '2025-06-01', N'Đang làm', 2,    9),
(N'Lý',     N'Ngọc',  N'Mai',   '2002-08-09', N'Nữ',  N'74',  N'Phan Đăng Lưu',        N'Phường 3',  N'Quận Bình Thạnh', N'TP. Hồ Chí Minh', '0901000010', N'Pha chế',  '2025-06-15', N'Đang làm', 1,    10),
(N'Dương',  N'Gia',   N'Bảo',   '2001-04-03', N'Nam', N'52',  N'Nguyễn Văn Cừ',        N'Phường 4',  N'Quận 5',          N'TP. Hồ Chí Minh', '0901000011', N'Thu ngân', '2025-09-01', N'Đang làm', 2,    11);
GO

INSERT INTO dbo.NV_TOAN_THOI_GIAN (MaNV, LuongCoBanThang) VALUES
(1, 18000000),
(2, 16000000),
(3,  9000000),
(6, 10000000),
(7,  9500000);
GO

INSERT INTO dbo.NV_BAN_THOI_GIAN (MaNV, DonGiaCongGio) VALUES
(4,  28000),
(5,  25000),
(8,  25000),
(9,  26000),
(10, 27000),
(11, 28000);
GO

INSERT INTO dbo.HANG_THANH_VIEN (TenHang, DiemToiThieu, PhanTramGiamGia) VALUES
(N'Đồng',         0,  0.00),
(N'Bạc',        100,  5.00),
(N'Vàng',       300, 10.00),
(N'Bạch Kim',   600, 15.00),
(N'Kim Cương', 1000, 20.00);
GO

INSERT INTO dbo.KHACH_HANG (Ho, TenDem, Ten, NgaySinh, GioiTinh) VALUES
(N'Trần',   N'Văn',   N'Bình', '1992-06-15', N'Nam'),
(N'Lê',     N'Quốc',  N'Thành','1995-09-20', N'Nam'),
(N'Phạm',   N'Thị',   N'Ánh',  '1998-03-12', N'Nữ'),
(N'Nguyễn', N'Minh',  N'Khôi', '1999-11-28', N'Nam'),
(N'Hoàng',  N'Thị',   N'Yến',  '2001-07-04', N'Nữ'),
(N'Đỗ',     N'Tuấn',  N'Kiệt', '1996-04-18', N'Nam'),
(N'Bùi',    N'Thu',   N'Trang','2002-01-20', N'Nữ'),
(N'Đặng',   N'Đình',  N'Khôi', '1997-08-08', N'Nam'),
(N'Ngô',    N'Thanh', N'Tùng', '1994-12-03', N'Nam'),
(N'Vũ',     N'Thùy',  N'Linh', '2003-05-19', N'Nữ');
GO

INSERT INTO dbo.KHACH_HANG_SDT (MaKH, SoDienThoai) VALUES
(1,  '0903123456'),
(1,  '0912123456'),
(2,  '0987654321'),
(3,  '0938112233'),
(4,  '0945223344'),
(4,  '0888223344'),
(5,  '0908334455'),
(6,  '0918445566'),
(7,  '0977556677'),
(8,  '0966778899'),
(9,  '0922889900'),
(10, '0933990011');
GO

INSERT INTO dbo.HOI_VIEN (MaKH, NgayDangKy, DiemTichLuy, MaHang, MaTK) VALUES
(1, CAST('2025-06-02 08:30:00' AS DATETIME2(0)),  150, 2, 12),
(2, CAST('2025-06-18 14:15:00' AS DATETIME2(0)),  420, 3, 13),
(3, CAST('2025-07-05 09:00:00' AS DATETIME2(0)),   50, 1, 14),
(4, CAST('2025-08-12 18:45:00' AS DATETIME2(0)),  750, 4, 15),
(5, CAST('2025-10-01 10:20:00' AS DATETIME2(0)), 1250, 5, 16),
(6, CAST('2025-10-15 16:00:00' AS DATETIME2(0)),   39, 1, NULL);
GO

INSERT INTO dbo.KHU_VUC (TenKhuVuc) VALUES
(N'Tầng 1 - Khu Phổ Thông'),
(N'Tầng 1 - Khu Thi Đấu'),
(N'Tầng 2 - Khu Máy Lạnh'),
(N'Tầng 2 - Khu Carom & Snooker'),
(N'Tầng 3 - Phòng VIP');
GO

INSERT INTO dbo.LOAI_BAN (TenLoai, MoTa) VALUES
(N'Pool 9 bi tiêu chuẩn', N'Bàn lỗ 9 feet tiêu chuẩn phục vụ khách chơi giải trí phổ thông'),
(N'Pool 9 bi thi đấu',    N'Bàn lỗ 9 feet chuẩn thi đấu quốc tế, mặt đá phẳng, vải nỉ Simonis 860'),
(N'Carom 3 băng',         N'Bàn phăng 3 băng tiêu chuẩn Hàn Quốc có hệ thống sưởi nhiệt mặt bàn'),
(N'Carom Libre',          N'Bàn phăng tự do (Libre/1 băng) phục vụ khách luyện cơ và giải trí'),
(N'Snooker 12 feet',      N'Bàn Snooker kích thước lớn 12 feet chuẩn Anh dành cho phòng VIP');
GO

INSERT INTO dbo.KHUNG_GIA (MaLoaiBan, SoThuTuKhung, TenKhung, LoaiNgayApDung, GioBatDau, GioKetThuc, DonGiaMoiGio) VALUES
(1, 1, N'Khung sáng ngày thường',       N'Ngày thường', '08:00:00', '12:00:00',  60000),
(1, 2, N'Khung chiều ngày thường',      N'Ngày thường', '12:00:00', '18:00:00',  75000),
(1, 3, N'Khung tối giờ vàng',           N'Ngày thường', '18:00:00', '23:59:59',  90000),
(1, 4, N'Khung ngày cuối tuần',         N'Cuối tuần',   '08:00:00', '18:00:00',  85000),
(1, 5, N'Khung tối cuối tuần',          N'Cuối tuần',   '18:00:00', '23:59:59', 100000),
(1, 6, N'Khung ngày lễ',                N'Ngày lễ',     '08:00:00', '23:59:59', 110000),

(2, 1, N'Khung sáng ngày thường',       N'Ngày thường', '08:00:00', '12:00:00',  80000),
(2, 2, N'Khung chiều ngày thường',      N'Ngày thường', '12:00:00', '18:00:00', 100000),
(2, 3, N'Khung tối giờ vàng',           N'Ngày thường', '18:00:00', '23:59:59', 120000),
(2, 4, N'Khung ngày cuối tuần',         N'Cuối tuần',   '08:00:00', '18:00:00', 110000),
(2, 5, N'Khung tối cuối tuần',          N'Cuối tuần',   '18:00:00', '23:59:59', 135000),
(2, 6, N'Khung ngày lễ',                N'Ngày lễ',     '08:00:00', '23:59:59', 150000),

(3, 1, N'Khung sáng ngày thường',       N'Ngày thường', '08:00:00', '12:00:00',  90000),
(3, 2, N'Khung chiều ngày thường',      N'Ngày thường', '12:00:00', '18:00:00', 110000),
(3, 3, N'Khung tối giờ vàng',           N'Ngày thường', '18:00:00', '23:59:59', 130000),
(3, 4, N'Khung ngày cuối tuần',         N'Cuối tuần',   '08:00:00', '18:00:00', 120000),
(3, 5, N'Khung tối cuối tuần',          N'Cuối tuần',   '18:00:00', '23:59:59', 145000),
(3, 6, N'Khung ngày lễ',                N'Ngày lễ',     '08:00:00', '23:59:59', 160000),

(4, 1, N'Khung sáng ngày thường',       N'Ngày thường', '08:00:00', '12:00:00',  55000),
(4, 2, N'Khung chiều ngày thường',      N'Ngày thường', '12:00:00', '18:00:00',  70000),
(4, 3, N'Khung tối giờ vàng',           N'Ngày thường', '18:00:00', '23:59:59',  85000),
(4, 4, N'Khung ngày cuối tuần',         N'Cuối tuần',   '08:00:00', '18:00:00',  75000),
(4, 5, N'Khung tối cuối tuần',          N'Cuối tuần',   '18:00:00', '23:59:59',  95000),
(4, 6, N'Khung ngày lễ',                N'Ngày lễ',     '08:00:00', '23:59:59', 105000),

(5, 1, N'Khung sáng ngày thường',       N'Ngày thường', '08:00:00', '12:00:00', 120000),
(5, 2, N'Khung chiều ngày thường',      N'Ngày thường', '12:00:00', '18:00:00', 150000),
(5, 3, N'Khung tối giờ vàng',           N'Ngày thường', '18:00:00', '23:59:59', 180000),
(5, 4, N'Khung ngày cuối tuần',         N'Cuối tuần',   '08:00:00', '18:00:00', 160000),
(5, 5, N'Khung tối cuối tuần',          N'Cuối tuần',   '18:00:00', '23:59:59', 200000),
(5, 6, N'Khung ngày lễ',                N'Ngày lễ',     '08:00:00', '23:59:59', 220000);
GO

INSERT INTO dbo.BAN (TenBan, SucChuaDeXuat, TrangThai, MaKhuVuc, MaLoaiBan) VALUES
(N'Bàn P01', 4, N'Trống',         1, 1),
(N'Bàn P02', 4, N'Đang chơi',     1, 1),
(N'Bàn P03', 6, N'Đã đặt',        1, 1),
(N'Bàn P04', 4, N'Trống',         2, 2),
(N'Bàn P05', 4, N'Đã đặt',        2, 2),
(N'Bàn P06', 6, N'Đã đặt',        3, 2),
(N'Bàn C01', 4, N'Trống',         3, 3),
(N'Bàn C02', 4, N'Đã đặt',        4, 3),
(N'Bàn L01', 4, N'Đang chơi',     4, 4),
(N'Bàn S01', 6, N'Trống',         5, 5),
(N'Bàn P07', 4, N'Đang bảo trì',  1, 1),
(N'Bàn L02', 4, N'Ngưng sử dụng', 4, 4);
GO

INSERT INTO dbo.PHIEU_DAT_BAN
    (ThoiDiemLap, GioBatDauDuKien, GioKetThucDuKien, SoNguoi, KenhTiepNhan, TrangThai, GhiChu, MaKH, MaNVTiepNhan)
VALUES
('2025-10-20 08:15:00', '2025-10-20 09:00:00', '2025-10-20 11:00:00', 4, N'Ứng dụng',    N'Đã chuyển thành phiên', N'Hội viên Trần Văn Bình đặt bàn Pool buổi sáng',         1, 3),
('2025-10-21 13:00:00', '2025-10-21 14:00:00', '2025-10-21 17:00:00', 4, N'Điện thoại',  N'Đã chuyển thành phiên', N'Hội viên Lê Quốc Thành đặt bàn thi đấu buổi chiều',     2, 4),
('2025-10-22 17:30:00', '2025-10-22 18:30:00', '2025-10-22 21:00:00', 2, N'Mạng xã hội', N'Đã chuyển thành phiên', N'Khách đặt bàn Carom 3 băng qua Zalo quán',              6, 11),

('2025-10-25 10:00:00', '2025-10-25 18:00:00', '2025-10-25 20:00:00', 5, N'Ứng dụng',    N'Đã xác nhận',           N'Hội viên Phạm Thị Ánh đặt bàn P03 tối cuối tuần',       3, 3),
('2025-10-25 11:20:00', '2025-10-25 18:30:00', '2025-10-25 21:30:00', 8, N'Điện thoại',  N'Đã xác nhận',           N'Nhóm 8 người đặt 2 bàn Pool thi đấu (P05 và P06)',      7, 4),
('2025-10-25 14:00:00', '2025-10-25 19:00:00', '2025-10-25 22:00:00', 4, N'Tại quầy',    N'Đã xác nhận',           N'Hội viên Hoàng Thị Yến đặt trực tiếp bàn Carom C02',    5, 11),

('2025-10-25 15:45:00', '2025-10-26 19:00:00', '2025-10-26 21:00:00', 4, N'Ứng dụng',    N'Chờ xác nhận',          N'Hội viên Nguyễn Minh Khôi đặt phòng VIP Snooker',       4, NULL),

('2025-10-18 09:30:00', '2025-10-18 15:00:00', '2025-10-18 17:00:00', 4, N'Điện thoại',  N'Đã hủy',                N'Khách bận việc đột xuất gọi báo hủy trước 3 tiếng',     8, 3),

('2025-10-19 16:00:00', '2025-10-19 19:00:00', '2025-10-19 21:00:00', 4, N'Mạng xã hội', N'Không đến',             N'Quá giờ đặt 30 phút liên hệ không nghe máy, hủy giữ',   9, 4);
GO

INSERT INTO dbo.GIU_BAN (MaDatBan, MaBan) VALUES
(1, 1),
(2, 4),
(3, 7),
(4, 3),
(5, 5),
(5, 6),
(6, 8),
(8, 1),
(9, 2);
GO

INSERT INTO dbo.DANH_MUC (TenDanhMuc) VALUES
(N'Nước giải khát'),
(N'Cà phê - Trà'),
(N'Bia'),
(N'Đồ ăn nhẹ'),
(N'Dịch vụ khác');
GO

INSERT INTO dbo.MAT_HANG (TenMatHang, DonViTinh, DonGiaNiemYet, TrangThaiKinhDoanh, SoLuongTon, MaDanhMuc) VALUES
(N'Nước suối Aquafina 500ml', N'Chai', 10000, N'Đang bán',  116, 1),
(N'Coca-Cola lon 330ml',      N'Lon',  15000, N'Đang bán',   89, 1),
(N'Sting dâu 330ml',          N'Chai', 15000, N'Đang bán',   77, 1),
(N'Red Bull lon 250ml',       N'Lon',  20000, N'Đang bán',    3, 1),
(N'Cà phê sữa đá',            N'Ly',   25000, N'Đang bán',   56, 2),
(N'Trà đào cam sả',           N'Ly',   35000, N'Đang bán',   35, 2),
(N'Bia Tiger lon 330ml',      N'Lon',  22000, N'Đang bán',  132, 3),
(N'Bia Heineken lon 330ml',   N'Lon',  25000, N'Đang bán',   46, 3),
(N'Bia Sài Gòn Special',      N'Chai', 20000, N'Ngừng bán',   0, 3),
(N'Đậu phộng rang',           N'Đĩa',  20000, N'Đang bán',   25, 4),
(N'Khô gà lá chanh',          N'Hộp',  45000, N'Đang bán',   24, 4),
(N'Mì xào bò',                N'Đĩa',  45000, N'Đang bán',   19, 4),
(N'Thuê gậy carom cao cấp',   N'Lượt', 30000, N'Đang bán',    8, 5),
(N'Thuê găng tay bida',       N'Lượt', 10000, N'Đang bán',   13, 5);
GO

INSERT INTO dbo.PHIEN_CHOI (GioBatDau, GioKetThuc, TrangThai, GhiChu, MaDatBan, MaNVMoPhien, MaKH) VALUES
('2025-10-19 17:00:00', '2025-10-19 19:00:00', N'Đã thanh toán', NULL,                                  NULL, 11, 8),
('2025-10-20 09:05:00', '2025-10-20 11:20:00', N'Đã thanh toán', N'Khách đến từ phiếu đặt qua ứng dụng', 1,    3,  1),
('2025-10-21 14:00:00', '2025-10-21 18:45:00', N'Đã thanh toán', N'Khách chơi quá giờ đặt 45 phút',      2,    4,  2),
('2025-10-22 18:30:00', '2025-10-22 21:10:00', N'Đã thanh toán', N'Khách xin chuyển sang bàn Pool P06',  3,    11, 6),
('2025-10-23 10:15:00', '2025-10-23 11:45:00', N'Đã thanh toán', NULL,                                  NULL, 3,  NULL),
('2025-10-24 19:00:00', '2025-10-24 21:30:00', N'Đã thanh toán', NULL,                                  NULL, 4,  7),
('2025-10-24 20:00:00', '2025-10-24 22:30:00', N'Đã kết thúc',   N'Hội viên chơi Snooker phòng VIP',    NULL, 11, 4),
('2025-10-25 09:30:00', '2025-10-25 11:00:00', N'Đã kết thúc',   NULL,                                  NULL, 1,  5),
('2025-10-25 15:00:00', NULL,                  N'Đang chơi',     NULL,                                  NULL, 3,  NULL),
('2025-10-25 15:30:00', NULL,                  N'Đang chơi',     NULL,                                  NULL, 4,  3);
GO

INSERT INTO dbo.DOAN_SU_DUNG_BAN (MaPhien, SoThuTuDoan, GioBatDauDung, GioKetThucDung, DonGiaApDung, MaBan, MaLoaiBan, SoThuTuKhung) VALUES
(1,  1, '2025-10-19 17:00:00', '2025-10-19 18:00:00', 110000, 4,  2, 4),
(1,  2, '2025-10-19 18:00:00', '2025-10-19 19:00:00', 135000, 4,  2, 5),
(2,  1, '2025-10-20 09:05:00', '2025-10-20 11:20:00',  60000, 1,  1, 1),
(3,  1, '2025-10-21 14:00:00', '2025-10-21 18:00:00', 100000, 4,  2, 2),
(3,  2, '2025-10-21 18:00:00', '2025-10-21 18:45:00', 120000, 4,  2, 3),
(4,  1, '2025-10-22 18:30:00', '2025-10-22 19:40:00', 130000, 7,  3, 3),
(4,  2, '2025-10-22 19:40:00', '2025-10-22 21:10:00', 120000, 6,  2, 3),
(5,  1, '2025-10-23 10:15:00', '2025-10-23 11:45:00',  60000, 2,  1, 1),
(6,  1, '2025-10-24 19:00:00', '2025-10-24 21:30:00',  85000, 9,  4, 3),
(7,  1, '2025-10-24 20:00:00', '2025-10-24 22:30:00', 180000, 10, 5, 3),
(8,  1, '2025-10-25 09:30:00', '2025-10-25 11:00:00',  85000, 1,  1, 4),
(9,  1, '2025-10-25 15:00:00', NULL,                   85000, 2,  1, 4),
(10, 1, '2025-10-25 15:30:00', NULL,                   75000, 9,  4, 4);
GO

INSERT INTO dbo.DONG_GOI_MON (MaPhien, SoThuTuDong, ThoiDiemGoi, SoLuong, DonGiaTaiThoiDiemGoi, TrangThaiPhucVu, GhiChu, MaMatHang, MaNVGhiNhan) VALUES
(1,  1, '2025-10-19 17:10:00', 4, 15000, N'Đã phục vụ',   NULL,                                  2,  9),
(1,  2, '2025-10-19 17:40:00', 2, 20000, N'Đã phục vụ',   NULL,                                  10, 9),
(1,  3, '2025-10-19 18:20:00', 4, 22000, N'Đã phục vụ',   NULL,                                  7,  5),
(2,  1, '2025-10-20 09:15:00', 2, 25000, N'Đã phục vụ',   N'Ít đường',                           5,  5),
(2,  2, '2025-10-20 10:30:00', 2, 10000, N'Đã phục vụ',   NULL,                                  1,  5),
(3,  1, '2025-10-21 14:10:00', 3, 35000, N'Đã phục vụ',   NULL,                                  6,  9),
(3,  2, '2025-10-21 15:00:00', 1, 30000, N'Đã phục vụ',   NULL,                                  13, 4),
(3,  3, '2025-10-21 16:30:00', 3, 15000, N'Đã phục vụ',   NULL,                                  3,  9),
(3,  4, '2025-10-21 17:20:00', 1, 45000, N'Đã hủy',       N'Khách đổi ý trước khi bếp chế biến', 12, 9),
(4,  1, '2025-10-22 18:45:00', 2, 22000, N'Đã phục vụ',   NULL,                                  7,  11),
(4,  2, '2025-10-22 19:50:00', 1, 45000, N'Đã phục vụ',   N'Mang sang bàn P06 sau khi chuyển',  11, 5),
(5,  1, '2025-10-23 10:20:00', 2, 10000, N'Đã phục vụ',   NULL,                                  1,  3),
(6,  1, '2025-10-24 19:05:00', 6, 22000, N'Đã phục vụ',   NULL,                                  7,  4),
(6,  2, '2025-10-24 19:30:00', 2, 20000, N'Đã phục vụ',   NULL,                                  10, 9),
(6,  3, '2025-10-24 20:40:00', 1, 45000, N'Đã phục vụ',   NULL,                                  12, 9),
(7,  1, '2025-10-24 20:10:00', 2, 25000, N'Đã phục vụ',   NULL,                                  8,  11),
(7,  2, '2025-10-24 20:15:00', 2, 10000, N'Đã phục vụ',   NULL,                                  14, 11),
(8,  1, '2025-10-25 09:40:00', 2, 25000, N'Đã phục vụ',   NULL,                                  5,  5),
(9,  1, '2025-10-25 15:05:00', 3, 15000, N'Đã phục vụ',   NULL,                                  2,  3),
(9,  2, '2025-10-25 15:40:00', 1, 20000, N'Chờ chế biến', NULL,                                  10, 5),
(10, 1, '2025-10-25 15:35:00', 2, 35000, N'Chờ chế biến', N'Ít đá',                              6,  4),
(10, 2, '2025-10-25 15:35:00', 1, 30000, N'Đã phục vụ',   NULL,                                  13, 4);
GO

INSERT INTO dbo.NHA_CUNG_CAP
    (TenNhaCungCap, DiaChi, SoDienThoai, Email)
VALUES
    (N'Công ty Thiết bị Bida An Phát', N'TP. Hồ Chí Minh', N'02838111001', N'anphat@example.com'),

    (N'Công ty Đồ uống Minh Long', N'Đồng Nai', N'02513822002', N'minhlong@example.com'),

    (N'Nhà cung cấp Thực phẩm Hưng Thịnh', N'Bình Dương', N'02743833003', N'hungthinh@example.com'),

    (N'Công ty Phụ kiện Bida Hoàng Gia', N'Hà Nội', N'02437844004', N'hoanggia@example.com'),

    (N'Công ty Thương mại Đại Phát', N'Đà Nẵng', N'02363855005', N'daiphat@example.com');

GO

INSERT INTO dbo.KHUYEN_MAI
    (TenChuongTrinh, HinhThucGiam, GiaTriGiam, NgayBatDau, NgayKetThuc)
VALUES
    (N'Ưu đãi cuối tuần', N'Phần trăm', 10.00, '2025-10-19', '2025-10-26'),

    (N'Khuyến mãi giờ vàng', N'Số tiền', 20000.00, '2025-10-19', '2025-10-22'),

    (N'Tri ân khách hàng', N'Phần trăm', 5.00, '2025-10-20', '2025-10-31'),

    (N'Ưu đãi đặc biệt', N'Số tiền', 30000.00, '2025-10-22', '2025-10-26'),

    (N'Khuyến mãi đã hết hạn', N'Phần trăm', 15.00, '2025-10-01', '2025-10-18');
GO

DECLARE @MaNVLap INT = 7;

INSERT INTO dbo.PHIEU_NHAP
    (NgayNhap, GhiChu, MaNCC, MaNVLap)
VALUES
    ('2025-10-15', N'Nhập phụ kiện và thiết bị bida đợt đầu', 1, @MaNVLap),

    ('2025-10-17', N'Nhập nước giải khát phục vụ khách hàng', 2, @MaNVLap),

    ('2025-10-19',N'Nhập thực phẩm và đồ ăn nhẹ', 3, @MaNVLap),

    ('2025-10-21', N'Nhập bổ sung phụ kiện bida', 4, @MaNVLap),

    ('2025-10-23', N'Nhập bổ sung hàng hóa cho câu lạc bộ', 5, @MaNVLap);

GO

DECLARE @P1 INT, @P2 INT, @P3 INT, @P4 INT, @P5 INT;

SELECT @P1 = MaPhieuNhap FROM dbo.PHIEU_NHAP
WHERE MaNCC = 1 AND NgayNhap = '2025-10-15';

SELECT @P2 = MaPhieuNhap FROM dbo.PHIEU_NHAP
WHERE MaNCC = 2 AND NgayNhap = '2025-10-17';

SELECT @P3 = MaPhieuNhap FROM dbo.PHIEU_NHAP
WHERE MaNCC = 3 AND NgayNhap = '2025-10-19';

SELECT @P4 = MaPhieuNhap FROM dbo.PHIEU_NHAP
WHERE MaNCC = 4 AND NgayNhap = '2025-10-21';

SELECT @P5 = MaPhieuNhap FROM dbo.PHIEU_NHAP
WHERE MaNCC = 5 AND NgayNhap = '2025-10-23';

IF @P1 IS NULL OR @P2 IS NULL OR @P3 IS NULL
   OR @P4 IS NULL OR @P5 IS NULL
BEGIN
    THROW 50501, N'Không tìm thấy đủ 5 phiếu nhập của Khang.', 1;
END;

IF (SELECT COUNT(*) FROM dbo.MAT_HANG
    WHERE MaMatHang BETWEEN 1 AND 11) <> 11
BEGIN
    THROW 50502, N'Không tìm thấy đủ mặt hàng có mã từ 1 đến 11.', 1;
END;

INSERT INTO dbo.CHI_TIET_NHAP
    (MaPhieuNhap, MaMatHang, SoLuongNhap, DonGiaNhap)
VALUES
    (@P1,  1, 10, 20000.00),
    (@P1,  2,  5, 50000.00),

    (@P2,  3, 20, 15000.00),
    (@P2,  4,  3, 18000.00),

    (@P3,  5, 10, 30000.00),
    (@P3,  6, 12, 25000.00),

    (@P4,  7,  8, 40000.00),
    (@P4,  8, 10, 35000.00),

    (@P5, 11, 15, 22000.00),
    (@P5, 10, 10, 45000.00);
GO

UPDATE pn
SET pn.TongTien = ct.Tong
FROM dbo.PHIEU_NHAP AS pn
JOIN (SELECT MaPhieuNhap, SUM(SoLuongNhap * DonGiaNhap) AS Tong
      FROM dbo.CHI_TIET_NHAP
      GROUP BY MaPhieuNhap) AS ct ON ct.MaPhieuNhap = pn.MaPhieuNhap;
GO

INSERT INTO dbo.HOA_DON
    (ThoiDiemLap, DiemCong, TrangThaiThanhToan, MaPhien, MaNVLap, MaKM, TienGioChoi, TienMon, TienGiam, TongPhaiTra,
     TienGiamTheoHang, TienGiamKhuyenMai)
VALUES
    ('2025-10-19T19:05:00', 0, N'Đã thanh toán', 1, 3, 1,    245000.00, 188000.00, 24500.00, 408500.00, 0.00, 24500.00),

    ('2025-10-20T11:25:00', 19, N'Đã thanh toán', 2, 4, 3,    135000.00,  70000.00,  6750.00, 198250.00, 0.00,  6750.00),

    ('2025-10-21T18:50:00', 67, N'Đã thanh toán', 3, 3, NULL, 490000.00, 180000.00,     0.00, 670000.00, 0.00,     0.00),

    ('2025-10-22T21:15:00', 39, N'Đã thanh toán', 4, 4, 4,    331667.00,  89000.00, 30000.00, 390667.00, 0.00, 30000.00),

    ('2025-10-23T11:50:00', 0, N'Đã thanh toán', 5, 3, NULL,  90000.00,  20000.00,     0.00, 110000.00, 0.00,     0.00),

    ('2025-10-24T21:35:00', 0, N'Đã thanh toán', 6, 4, NULL, 212500.00, 217000.00,     0.00, 429500.00, 0.00,     0.00);
GO

INSERT INTO dbo.GIAO_DICH_THANH_TOAN
    (ThoiDiemThanhToan, SoTien, PhuongThuc,
     MaThamChieu, TrangThai, MaHoaDon, MaNVXacNhan)
VALUES
    ('2025-10-19T19:10:00', 408500.00, N'Tiền mặt',        NULL,             N'Thành công', 1, 3),

    ('2025-10-20T11:30:00', 100000.00, N'Chuyển khoản/QR', N'CK20251020001', N'Thành công', 2, 4),

    ('2025-10-20T11:35:00',  98250.00, N'Tiền mặt',        NULL,             N'Thành công', 2, 4),

    ('2025-10-21T18:55:00', 670000.00, N'Ví điện tử',      N'VDT20251021001', N'Thành công', 3, 3),

    ('2025-10-22T21:19:00',  50000.00, N'Chuyển khoản/QR', N'CK20251022001', N'Thất bại',    4, 4),

    ('2025-10-22T21:20:00', 390667.00, N'Chuyển khoản/QR', N'CK20251022002', N'Thành công', 4, 4),

    ('2025-10-23T11:55:00', 110000.00, N'Tiền mặt',        NULL,             N'Thành công', 5, 3),

    ('2025-10-24T21:40:00', 200000.00, N'Tiền mặt',        NULL,             N'Thành công', 6, 4),

    ('2025-10-24T21:45:00', 229500.00, N'Chuyển khoản/QR', N'CK20251024001', N'Thành công', 6, 4);
GO
