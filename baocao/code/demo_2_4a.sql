-- 2.4a Dự báo số ngày tồn kho của mọi mặt hàng (kỳ xét 7 ngày; số âm là mã lỗi)
SELECT mh.MaMatHang, mh.TenMatHang, mh.SoLuongTon,
       dbo.fn_DuBaoSoNgayTonKho(mh.MaMatHang, 7, NULL) AS SoNgayDuBao
FROM dbo.MAT_HANG AS mh
ORDER BY mh.MaMatHang;
