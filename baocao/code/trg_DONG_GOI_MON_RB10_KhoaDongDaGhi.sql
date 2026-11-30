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
