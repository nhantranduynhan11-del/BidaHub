-- 2.4c Số bàn trống của từng loại bàn trong hai khung giờ ngày 25/10/2025
SELECT lb.MaLoaiBan, lb.TenLoai,
       dbo.fn_DemBanTrong(lb.MaLoaiBan, '2025-10-25 12:00:00', '2025-10-25 14:00:00') AS Trong_12h_14h,
       dbo.fn_DemBanTrong(lb.MaLoaiBan, '2025-10-25 18:00:00', '2025-10-25 20:00:00') AS Trong_18h_20h
FROM dbo.LOAI_BAN AS lb
ORDER BY lb.MaLoaiBan;
