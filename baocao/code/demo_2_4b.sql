-- 2.4b Các ca của fn_DuBaoSoNgayTonKho
DECLARE @KetQua NVARCHAR(4000);
SELECT @KetQua = STRING_AGG(CONCAT(CASE WHEN v.ThucTe = v.MongDoi THEN N'  ĐẠT        ' ELSE N'  KHÔNG ĐẠT  ' END,
                                   v.Ca, N'  ->  ', v.ThucTe), NCHAR(13) + NCHAR(10)) WITHIN GROUP (ORDER BY v.STT)
FROM (SELECT x.STT, x.Ca, x.MongDoi, dbo.fn_DuBaoSoNgayTonKho(x.MaMatHang, x.SoNgay, NULL) AS ThucTe
      FROM (VALUES (1, N'2.4b thuê gậy (tồn 8, bán 2 trong 7 ngày) = 28.0',   13,   7, CAST(28.0 AS DECIMAL(18,1))),
                   (2, N'2.4b bia Tiger (tồn 132, bán 12 trong 7 ngày) = 77.0', 7,   7, CAST(77.0 AS DECIMAL(18,1))),
                   (3, N'2.4b mặt hàng không tồn tại = -1',                  9999,   7, CAST(-1.0 AS DECIMAL(18,1))),
                   (4, N'2.4b số ngày xét bằng 0 = -2',                         1,   0, CAST(-2.0 AS DECIMAL(18,1))),
                   (5, N'2.4b mặt hàng đã ngừng bán = -3',                      9,   7, CAST(-3.0 AS DECIMAL(18,1))),
                   (6, N'2.4b không có lịch sử bán trong kỳ = -4',              4,   7, CAST(-4.0 AS DECIMAL(18,1)))
           ) AS x (STT, Ca, MaMatHang, SoNgay, MongDoi)) AS v;
PRINT @KetQua;
GO
