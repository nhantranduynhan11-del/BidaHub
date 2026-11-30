CREATE TABLE dbo.NHA_CUNG_CAP
(
    MaNCC               INT IDENTITY(1,1)   NOT NULL,
    TenNhaCungCap       NVARCHAR(150)       NOT NULL,
    DiaChi              NVARCHAR(255)       NULL,
    SoDienThoai         NVARCHAR(20)        NULL,
    Email               NVARCHAR(254)       NULL,

    CONSTRAINT PK_NhaCungCap PRIMARY KEY (MaNCC),
    CONSTRAINT CK_NhaCungCap_Ten CHECK (LEN(LTRIM(RTRIM(TenNhaCungCap))) > 0),
    CONSTRAINT CK_NhaCungCap_Email CHECK (Email IS NULL OR (Email LIKE N'_%@_%._%' AND Email NOT LIKE N'% %'
        AND LEN(Email) - LEN(REPLACE(Email, N'@', N'')) = 1))
);
GO

CREATE TABLE dbo.KHUYEN_MAI
(
    MaKM                INT IDENTITY(1,1)   NOT NULL,
    TenChuongTrinh      NVARCHAR(150)       NOT NULL,
    HinhThucGiam        NVARCHAR(30)        NOT NULL,
    GiaTriGiam          DECIMAL(18,2)       NOT NULL,
    NgayBatDau          DATE                NOT NULL,
    NgayKetThuc         DATE                NOT NULL,

    CONSTRAINT PK_KhuyenMai PRIMARY KEY (MaKM),
    CONSTRAINT CK_KhuyenMai_Ten CHECK (LEN(LTRIM(RTRIM(TenChuongTrinh))) > 0),
    CONSTRAINT CK_KhuyenMai_HinhThuc CHECK (HinhThucGiam IN (N'Phần trăm', N'Số tiền')),
    CONSTRAINT CK_KhuyenMai_GiaTri CHECK (GiaTriGiam >= 0
        AND (HinhThucGiam <> N'Phần trăm' OR GiaTriGiam <= 100)),     -- RB13
    CONSTRAINT CK_KhuyenMai_Ngay CHECK (NgayKetThuc >= NgayBatDau)    -- RB13
);
GO

CREATE TABLE dbo.PHIEU_NHAP
(
    MaPhieuNhap         INT IDENTITY(1,1)   NOT NULL,
    NgayNhap            DATE                NOT NULL,
    GhiChu              NVARCHAR(500)       NULL,
    MaNCC               INT                 NOT NULL,
    MaNVLap             INT                 NOT NULL,
    TongTien            DECIMAL(18,2)       NOT NULL CONSTRAINT DF_PhieuNhap_TongTien DEFAULT 0,   -- trigger cập nhật

    CONSTRAINT PK_PhieuNhap PRIMARY KEY (MaPhieuNhap),
    CONSTRAINT FK_PhieuNhap_NhaCungCap FOREIGN KEY (MaNCC) REFERENCES dbo.NHA_CUNG_CAP(MaNCC),
    CONSTRAINT FK_PhieuNhap_NhanVien FOREIGN KEY (MaNVLap) REFERENCES dbo.NHAN_VIEN(MaNV),
    CONSTRAINT CK_PhieuNhap_TongTien CHECK (TongTien >= 0),
    CONSTRAINT CK_PhieuNhap_NgayNhap CHECK (NgayNhap <= CAST(GETDATE() AS DATE))   -- RB11
);
GO

CREATE TABLE dbo.CHI_TIET_NHAP
(
    MaPhieuNhap         INT                 NOT NULL,
    MaMatHang           INT                 NOT NULL,
    SoLuongNhap         INT                 NOT NULL,
    DonGiaNhap          DECIMAL(18,2)       NOT NULL,

    CONSTRAINT PK_ChiTietNhap PRIMARY KEY (MaPhieuNhap, MaMatHang),
    CONSTRAINT FK_ChiTietNhap_PhieuNhap FOREIGN KEY (MaPhieuNhap) REFERENCES dbo.PHIEU_NHAP(MaPhieuNhap),
    CONSTRAINT FK_ChiTietNhap_MatHang FOREIGN KEY (MaMatHang) REFERENCES dbo.MAT_HANG(MaMatHang),
    CONSTRAINT CK_ChiTietNhap_SoLuong CHECK (SoLuongNhap > 0),     -- RB11
    CONSTRAINT CK_ChiTietNhap_DonGia CHECK (DonGiaNhap > 0)        -- RB11
);
GO

CREATE TABLE dbo.HOA_DON
(
    MaHoaDon            INT IDENTITY(1,1)   NOT NULL,
    ThoiDiemLap         DATETIME2(0)        NOT NULL CONSTRAINT DF_HoaDon_ThoiDiemLap DEFAULT SYSDATETIME(),
    TienGioChoi         DECIMAL(18,2)       NOT NULL CONSTRAINT DF_HoaDon_TienGioChoi DEFAULT 0,
    TienMon             DECIMAL(18,2)       NOT NULL CONSTRAINT DF_HoaDon_TienMon DEFAULT 0,
    TienGiam            DECIMAL(18,2)       NOT NULL CONSTRAINT DF_HoaDon_TienGiam DEFAULT 0,
    TienGiamTheoHang    DECIMAL(18,2)       NOT NULL CONSTRAINT DF_HoaDon_TienGiamTheoHang DEFAULT 0,   -- RB13: phần giảm theo hạng hội viên
    TienGiamKhuyenMai   DECIMAL(18,2)       NOT NULL CONSTRAINT DF_HoaDon_TienGiamKhuyenMai DEFAULT 0,  -- RB13: phần giảm theo khuyến mãi
    TongPhaiTra         DECIMAL(18,2)       NOT NULL CONSTRAINT DF_HoaDon_TongPhaiTra DEFAULT 0,
    DiemCong            INT                 NOT NULL CONSTRAINT DF_HoaDon_DiemCong DEFAULT 0,
    TrangThaiThanhToan  NVARCHAR(30)        NOT NULL CONSTRAINT DF_HoaDon_TrangThai DEFAULT N'Chưa thanh toán',
    MaPhien             INT                 NOT NULL,
    MaNVLap             INT                 NOT NULL,
    MaKM                INT                 NULL,

    CONSTRAINT PK_HoaDon PRIMARY KEY (MaHoaDon),
    CONSTRAINT UQ_HoaDon_MaPhien UNIQUE (MaPhien),                 -- mỗi phiên tối đa 1 hóa đơn (FK 1:1)
    CONSTRAINT FK_HoaDon_PhienChoi FOREIGN KEY (MaPhien) REFERENCES dbo.PHIEN_CHOI(MaPhien),
    CONSTRAINT FK_HoaDon_NhanVien FOREIGN KEY (MaNVLap) REFERENCES dbo.NHAN_VIEN(MaNV),
    CONSTRAINT FK_HoaDon_KhuyenMai FOREIGN KEY (MaKM) REFERENCES dbo.KHUYEN_MAI(MaKM),
    CONSTRAINT CK_HoaDon_DiemCong CHECK (DiemCong >= 0),
    CONSTRAINT CK_HoaDon_TrangThai CHECK (TrangThaiThanhToan IN (N'Chưa thanh toán', N'Thanh toán một phần', N'Đã thanh toán')),
    CONSTRAINT CK_HoaDon_Tien CHECK (TienGioChoi >= 0 AND TienMon >= 0 AND TienGiam >= 0
        AND TienGiam <= TienGioChoi + TienMon),                                        -- RB13
    CONSTRAINT CK_HoaDon_PhanBoGiam CHECK (TienGiamTheoHang >= 0 AND TienGiamKhuyenMai >= 0
        AND TienGiam = TienGiamTheoHang + TienGiamKhuyenMai),                          -- RB13 (trước đây thêm trong file trigger riêng của Khang)
    CONSTRAINT CK_HoaDon_TongPhaiTra CHECK (TongPhaiTra = TienGioChoi + TienMon - TienGiam),
    CONSTRAINT CK_HoaDon_LamTronDong CHECK (TienGioChoi = ROUND(TienGioChoi, 0) AND TienMon = ROUND(TienMon, 0)
        AND TienGiam = ROUND(TienGiam, 0))                                              -- RB9
);
GO

CREATE TABLE dbo.GIAO_DICH_THANH_TOAN
(
    MaGD                INT IDENTITY(1,1)   NOT NULL,
    ThoiDiemThanhToan   DATETIME2(0)        NOT NULL CONSTRAINT DF_GiaoDich_ThoiDiem DEFAULT SYSDATETIME(),
    SoTien              DECIMAL(18,2)       NOT NULL,
    PhuongThuc          NVARCHAR(30)        NOT NULL,
    MaThamChieu         NVARCHAR(100)       NULL,
    TrangThai           NVARCHAR(30)        NOT NULL,
    MaHoaDon            INT                 NOT NULL,
    MaNVXacNhan         INT                 NOT NULL,

    CONSTRAINT PK_GiaoDich PRIMARY KEY (MaGD),
    CONSTRAINT FK_GiaoDich_HoaDon FOREIGN KEY (MaHoaDon) REFERENCES dbo.HOA_DON(MaHoaDon),
    CONSTRAINT FK_GiaoDich_NhanVien FOREIGN KEY (MaNVXacNhan) REFERENCES dbo.NHAN_VIEN(MaNV),
    CONSTRAINT CK_GiaoDich_SoTien CHECK (SoTien > 0),              -- RB14
    CONSTRAINT CK_GiaoDich_PhuongThuc CHECK (PhuongThuc IN (N'Tiền mặt', N'Chuyển khoản/QR', N'Ví điện tử')),
    CONSTRAINT CK_GiaoDich_TrangThai CHECK (TrangThai IN (N'Thành công', N'Thất bại'))
);
GO
