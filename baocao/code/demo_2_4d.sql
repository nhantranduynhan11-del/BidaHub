-- 2.4d Các ca của fn_DemBanTrong
DECLARE @KetQua NVARCHAR(4000);
SELECT @KetQua = STRING_AGG(CONCAT(CASE WHEN v.ThucTe = v.MongDoi THEN N'  ĐẠT        ' ELSE N'  KHÔNG ĐẠT  ' END,
                                   v.Ca, N'  ->  ', v.ThucTe), NCHAR(13) + NCHAR(10)) WITHIN GROUP (ORDER BY v.STT)
FROM (SELECT x.STT, x.Ca, x.MongDoi, dbo.fn_DemBanTrong(x.MaLoaiBan, x.BatDau, x.KetThuc) AS ThucTe
      FROM (VALUES (1, N'2.4d Pool tiêu chuẩn 12:00-14:00 (chỉ trừ bàn bảo trì) = 3', 1, '2025-10-25 12:00:00', '2025-10-25 14:00:00', 3),
                   (2, N'2.4d Pool tiêu chuẩn 18:00-20:00 (trừ bàn đang chơi, đã đặt, bảo trì) = 1', 1, '2025-10-25 18:00:00', '2025-10-25 20:00:00', 1),
                   (3, N'2.4d Pool thi đấu 18:30-21:30 (trừ hai bàn đã đặt) = 1', 2, '2025-10-25 18:30:00', '2025-10-25 21:30:00', 1),
                   (4, N'2.4d Carom Libre 16:00-18:00 (bàn đang chơi, bàn ngưng sử dụng) = 0', 4, '2025-10-25 16:00:00', '2025-10-25 18:00:00', 0),
                   (5, N'2.4d giờ kết thúc trước giờ bắt đầu = -1', 1, '2025-10-25 20:00:00', '2025-10-25 18:00:00', -1),
                   (6, N'2.4d loại bàn không tồn tại = -2', 999, '2025-10-25 18:00:00', '2025-10-25 20:00:00', -2)
           ) AS x (STT, Ca, MaLoaiBan, BatDau, KetThuc, MongDoi)) AS v;
PRINT @KetQua;
GO
