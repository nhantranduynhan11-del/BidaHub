-- 2.3d Thống kê doanh thu tháng 10/2025, rồi chỉ giữ các ngày đạt từ 1.000.000 đồng
EXEC dbo.sp_ThongKeDoanhThu '2025-10-01', '2025-10-31', 0;
EXEC dbo.sp_ThongKeDoanhThu '2025-10-01', '2025-10-31', 1000000;
GO
