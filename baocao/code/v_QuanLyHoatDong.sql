CREATE OR ALTER VIEW dbo.v_QuanLyHoatDong
AS
SELECT nv.MaNV, tk.MaTK
FROM dbo.NHAN_VIEN AS nv
JOIN dbo.TAI_KHOAN AS tk ON tk.MaTK = nv.MaTK
JOIN dbo.DUOC_CAP AS dc  ON dc.MaTK = tk.MaTK
JOIN dbo.VAI_TRO AS vt   ON vt.MaVaiTro = dc.MaVaiTro
WHERE nv.ChucVu = N'Quản lý'
  AND nv.TinhTrangLamViec = N'Đang làm'
  AND tk.TrangThai = N'Hoạt động'
  AND vt.TenVaiTro = N'Quản lý';
GO
