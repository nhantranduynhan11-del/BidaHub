CREATE TABLE dbo.TAI_KHOAN
(
    MaTK            INT IDENTITY(1,1)   NOT NULL,
    TenDangNhap     NVARCHAR(50)        NOT NULL,
    MatKhau         CHAR(64)            NOT NULL,   -- mã băm SHA-256 dạng hex
    Email           NVARCHAR(50)        NOT NULL,
    TrangThai       NVARCHAR(50)        NOT NULL CONSTRAINT DF_TaiKhoan_TrangThai DEFAULT N'Hoạt động',
    NgayTao         DATETIME2(0)        NOT NULL CONSTRAINT DF_TaiKhoan_NgayTao DEFAULT SYSDATETIME(),

    CONSTRAINT PK_TaiKhoan PRIMARY KEY (MaTK),
    CONSTRAINT UQ_TaiKhoan_TenDangNhap UNIQUE (TenDangNhap),   -- RB1
    CONSTRAINT UQ_TaiKhoan_Email UNIQUE (Email),               -- RB1
    CONSTRAINT CK_TaiKhoan_TrangThai CHECK (TrangThai IN (N'Hoạt động', N'Bị khóa')),
    CONSTRAINT CK_TaiKhoan_TenDangNhap CHECK (LEN(TenDangNhap) >= 6 AND TenDangNhap NOT LIKE N'% %'),  -- RB1
    CONSTRAINT CK_TaiKhoan_MatKhauBam CHECK (LEN(MatKhau) = 64
        AND MatKhau COLLATE Latin1_General_BIN NOT LIKE '%[^0-9a-fA-F]%'),                           -- RB1
    CONSTRAINT CK_TaiKhoan_Email CHECK (Email LIKE N'_%@_%._%' AND Email NOT LIKE N'% %'
        AND LEN(Email) - LEN(REPLACE(Email, N'@', N'')) = 1)
);
GO

CREATE TABLE dbo.VAI_TRO
(
    MaVaiTro        INT IDENTITY(1,1)   NOT NULL,
    TenVaiTro       NVARCHAR(50)        NOT NULL,
    MoTa            NVARCHAR(255)       NULL,

    CONSTRAINT PK_VaiTro PRIMARY KEY (MaVaiTro),
    CONSTRAINT UQ_VaiTro_Ten UNIQUE (TenVaiTro),
    CONSTRAINT CK_VaiTro_Ten CHECK (TenVaiTro IN (N'Quản lý', N'Thu ngân', N'Phục vụ', N'Pha chế', N'Thủ kho', N'Hội viên'))
);
GO

CREATE TABLE dbo.DUOC_CAP
(
    MaTK            INT                 NOT NULL,
    MaVaiTro        INT                 NOT NULL,
    NgayCap         DATETIME2(0)        NOT NULL CONSTRAINT DF_DuocCap_NgayCap DEFAULT SYSDATETIME(),

    CONSTRAINT PK_DuocCap PRIMARY KEY (MaTK, MaVaiTro),
    CONSTRAINT FK_DuocCap_TaiKhoan FOREIGN KEY (MaTK) REFERENCES dbo.TAI_KHOAN(MaTK),
    CONSTRAINT FK_DuocCap_VaiTro FOREIGN KEY (MaVaiTro) REFERENCES dbo.VAI_TRO(MaVaiTro)
);
GO

CREATE TABLE dbo.NHAN_VIEN
(
    MaNV                INT IDENTITY(1,1)   NOT NULL,
    Ho                  NVARCHAR(50)        NOT NULL,
    TenDem              NVARCHAR(50)        NULL,
    Ten                 NVARCHAR(50)        NOT NULL,
    NgaySinh            DATE                NOT NULL,
    GioiTinh            NVARCHAR(10)        NOT NULL,
    SoNha               NVARCHAR(50)        NOT NULL,
    Duong               NVARCHAR(50)        NOT NULL,
    PhuongXa            NVARCHAR(50)        NOT NULL,
    QuanHuyen           NVARCHAR(50)        NOT NULL,
    TinhThanhPho        NVARCHAR(50)        NOT NULL,
    SoDienThoai         VARCHAR(10)         NOT NULL,
    ChucVu              NVARCHAR(50)        NOT NULL,
    NgayVaoLam          DATE                NOT NULL,
    TinhTrangLamViec    NVARCHAR(50)        NOT NULL CONSTRAINT DF_NhanVien_TinhTrangLamViec DEFAULT N'Đang làm',
    MaTK                INT                 NOT NULL,
    MaNVGiamSat         INT                 NULL,

    CONSTRAINT PK_NhanVien PRIMARY KEY (MaNV),
    CONSTRAINT UQ_NhanVien_MaTK UNIQUE (MaTK),     -- 1 tài khoản chỉ gắn 1 nhân viên (FK 1:1)
    CONSTRAINT FK_NhanVien_TaiKhoan FOREIGN KEY (MaTK) REFERENCES dbo.TAI_KHOAN(MaTK),
    CONSTRAINT FK_NhanVien_GiamSat FOREIGN KEY (MaNVGiamSat) REFERENCES dbo.NHAN_VIEN(MaNV),
    CONSTRAINT CK_NhanVien_GioiTinh CHECK (GioiTinh IN (N'Nam', N'Nữ', N'Khác')),
    CONSTRAINT CK_NhanVien_ChucVu CHECK (ChucVu IN (N'Quản lý', N'Thu ngân', N'Phục vụ', N'Pha chế', N'Thủ kho')),
    CONSTRAINT CK_NhanVien_TinhTrangLamViec CHECK (TinhTrangLamViec IN (N'Đang làm', N'Đã nghỉ')),
    CONSTRAINT CK_NhanVien_SoDienThoai CHECK (SoDienThoai LIKE '0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'),
    CONSTRAINT CK_NhanVien_Du18Tuoi CHECK (DATEADD(YEAR, 18, NgaySinh) <= NgayVaoLam),          -- RB3
    CONSTRAINT CK_NhanVien_KhongTuGiamSat CHECK (MaNVGiamSat IS NULL OR MaNVGiamSat <> MaNV)    -- RB3
);
GO

CREATE TABLE dbo.NV_TOAN_THOI_GIAN
(
    MaNV                INT                 NOT NULL,
    LuongCoBanThang     DECIMAL(12,0)       NOT NULL,

    CONSTRAINT PK_NVToanThoiGian PRIMARY KEY (MaNV),
    CONSTRAINT FK_NVToanThoiGian_NhanVien FOREIGN KEY (MaNV) REFERENCES dbo.NHAN_VIEN(MaNV),
    CONSTRAINT CK_NVToanThoiGian_Luong CHECK (LuongCoBanThang > 0)
);
GO

CREATE TABLE dbo.NV_BAN_THOI_GIAN
(
    MaNV                INT                 NOT NULL,
    DonGiaCongGio       DECIMAL(12,0)       NOT NULL,

    CONSTRAINT PK_NVBanThoiGian PRIMARY KEY (MaNV),
    CONSTRAINT FK_NVBanThoiGian_NhanVien FOREIGN KEY (MaNV) REFERENCES dbo.NHAN_VIEN(MaNV),
    CONSTRAINT CK_NVBanThoiGian_DonGia CHECK (DonGiaCongGio > 0)
);
GO
