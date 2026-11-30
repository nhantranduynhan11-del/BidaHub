CREATE TABLE dbo.HANG_THANH_VIEN
(
    MaHang              INT IDENTITY(1,1)   NOT NULL,
    TenHang             NVARCHAR(50)        NOT NULL,
    DiemToiThieu        INT                 NOT NULL CONSTRAINT DF_HangThanhVien_DiemToiThieu DEFAULT 0,
    PhanTramGiamGia     DECIMAL(5,2)        NOT NULL CONSTRAINT DF_HangThanhVien_PhanTramGiamGia DEFAULT 0,

    CONSTRAINT PK_HangThanhVien PRIMARY KEY (MaHang),
    CONSTRAINT UQ_HangThanhVien_DiemToiThieu UNIQUE (DiemToiThieu),                          -- RB15
    CONSTRAINT CK_HangThanhVien_DiemToiThieu CHECK (DiemToiThieu >= 0),
    CONSTRAINT CK_HangThanhVien_PhanTramGiamGia CHECK (PhanTramGiamGia BETWEEN 0 AND 100)     -- RB15
);
GO

CREATE TABLE dbo.KHACH_HANG
(
    MaKH                INT IDENTITY(1,1)   NOT NULL,
    Ho                  NVARCHAR(30)        NOT NULL,
    TenDem              NVARCHAR(30)        NULL,
    Ten                 NVARCHAR(30)        NOT NULL,
    NgaySinh            DATE                NULL,
    GioiTinh            NVARCHAR(10)        NULL,

    CONSTRAINT PK_KhachHang PRIMARY KEY (MaKH),
    CONSTRAINT CK_KhachHang_GioiTinh CHECK (GioiTinh IS NULL OR GioiTinh IN (N'Nam', N'Nữ', N'Khác'))
);
GO

CREATE TABLE dbo.KHACH_HANG_SDT
(
    MaKH                INT                 NOT NULL,   -- FK, không phải IDENTITY
    SoDienThoai         VARCHAR(10)         NOT NULL,

    CONSTRAINT PK_KhachHangSDT PRIMARY KEY (MaKH, SoDienThoai),
    CONSTRAINT FK_KhachHangSDT_KhachHang FOREIGN KEY (MaKH)
        REFERENCES dbo.KHACH_HANG(MaKH) ON DELETE CASCADE,
    CONSTRAINT CK_KhachHangSDT_SoDienThoai CHECK (SoDienThoai LIKE '0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]')
);
GO

CREATE TABLE dbo.HOI_VIEN
(
    MaKH                INT                 NOT NULL,   -- lớp con của KHACH_HANG: dùng chung mã, không IDENTITY
    NgayDangKy          DATETIME2(0)        NOT NULL CONSTRAINT DF_HoiVien_NgayDangKy DEFAULT SYSDATETIME(),
    DiemTichLuy         INT                 NOT NULL CONSTRAINT DF_HoiVien_DiemTichLuy DEFAULT 0,
    MaHang              INT                 NOT NULL,
    MaTK                INT                 NULL,       -- hội viên đăng ký tại quầy có thể chưa có tài khoản

    CONSTRAINT PK_HoiVien PRIMARY KEY (MaKH),
    CONSTRAINT FK_HoiVien_KhachHang FOREIGN KEY (MaKH)
        REFERENCES dbo.KHACH_HANG(MaKH) ON DELETE CASCADE,
    CONSTRAINT FK_HoiVien_HangThanhVien FOREIGN KEY (MaHang) REFERENCES dbo.HANG_THANH_VIEN(MaHang),
    CONSTRAINT FK_HoiVien_TaiKhoan FOREIGN KEY (MaTK) REFERENCES dbo.TAI_KHOAN(MaTK),
    CONSTRAINT CK_HoiVien_DiemTichLuy CHECK (DiemTichLuy >= 0)
);
GO

-- FK 1:1 cho phép NULL => unique có điều kiện (UNIQUE thường chỉ cho 1 dòng NULL)
CREATE UNIQUE INDEX UQ_HoiVien_MaTK ON dbo.HOI_VIEN(MaTK) WHERE MaTK IS NOT NULL;
GO
