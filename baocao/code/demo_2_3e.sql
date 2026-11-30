-- 2.3e Thống kê với khoảng ngày ngược (mong đợi 50571)
BEGIN TRY
    EXEC dbo.sp_ThongKeDoanhThu '2025-10-31', '2025-10-01', 0;
    PRINT N'  KHÔNG ĐẠT  2.3e tham số sai không bị chặn';
END TRY
BEGIN CATCH EXEC #Loi N'2.3e thống kê với từ ngày sau đến ngày', 50571; END CATCH;
GO
