-- 2.3f Thống kê với doanh thu tối thiểu âm (mong đợi 50572)
BEGIN TRY
    EXEC dbo.sp_ThongKeDoanhThu '2025-10-01', '2025-10-31', -1;
    PRINT N'  KHÔNG ĐẠT  2.3f tham số sai không bị chặn';
END TRY
BEGIN CATCH EXEC #Loi N'2.3f thống kê với doanh thu tối thiểu âm', 50572; END CATCH;
GO
