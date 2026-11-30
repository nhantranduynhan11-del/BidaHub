CREATE OR ALTER FUNCTION dbo.fn_NhanVienDangHoatDong (@MaNV INT)
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1
                             FROM dbo.NHAN_VIEN AS nv
                             JOIN dbo.TAI_KHOAN AS tk ON tk.MaTK = nv.MaTK
                             WHERE nv.MaNV = @MaNV
                               AND nv.TinhTrangLamViec = N'Đang làm'
                               AND tk.TrangThai = N'Hoạt động')
                THEN 1 ELSE 0 END;
END;
GO
