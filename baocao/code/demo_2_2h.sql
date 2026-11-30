-- 2.2h Trigger 2: sửa tay TongTien của phiếu nhập (mong đợi 50514)
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.PHIEU_NHAP SET TongTien = TongTien + 1000
    WHERE MaPhieuNhap = (SELECT MIN(MaPhieuNhap) FROM dbo.CHI_TIET_NHAP);
    ROLLBACK TRANSACTION; PRINT N'  KHÔNG ĐẠT  2.2h lệnh sai không bị chặn';
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; EXEC #Loi N'2.2h sửa tay TongTien của phiếu nhập', 50514; END CATCH;
GO
