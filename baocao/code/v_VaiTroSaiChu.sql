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
