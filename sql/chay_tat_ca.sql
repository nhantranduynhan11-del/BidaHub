-- ============================================================================
-- sql/chay_tat_ca.sql: dựng lại toàn bộ CSDL BidaHub trong một lần chạy.
--
-- CHÚ Ý: 00_tao_csdl.sql XÓA CSDL BidaHub đang có rồi tạo lại từ đầu.
--
-- Cách chạy (chọn một):
--   1. Dòng lệnh, đứng trong thư mục sql của repo:
--        sqlcmd -S .\SQLEXPRESS -E -C -f 65001 -i chay_tat_ca.sql
--   2. SSMS: mở file, bật Query > SQLCMD Mode, sửa ThuMuc bên dưới thành đường dẫn đầy đủ
--      tới thư mục sql trên máy mình (ví dụ "E:\BidaHub\sql"), rồi F5.
--
-- Thứ tự: tạo CSDL -> bảng -> dữ liệu mẫu (nạp trước trigger) -> trigger -> thủ tục -> hàm.
-- Kịch bản 98_kiem_thu.sql (kiểm thử đầy đủ) và 99_demo.sql (trình bày) chạy riêng sau khi dựng xong.
-- ============================================================================
:setvar ThuMuc "."
:on error exit
-- Mỗi file được nạp đều kết thúc bằng GO; có thêm GO trước mỗi PRINT để PRINT luôn nằm ở lô riêng.

SET QUOTED_IDENTIFIER ON;   -- cần cho chỉ mục có điều kiện (WHERE) trong 01_bang
GO

PRINT N'1/6 Tạo CSDL';
:r $(ThuMuc)\00_tao_csdl.sql

GO
PRINT N'2/6 Tạo bảng';
:r $(ThuMuc)\01_bang.sql

GO
PRINT N'3/6 Nạp dữ liệu mẫu';
:r $(ThuMuc)\02_du_lieu.sql

GO
PRINT N'4/6 Tạo trigger';
:r $(ThuMuc)\03_trigger.sql

GO
PRINT N'5/6 Tạo thủ tục';
:r $(ThuMuc)\04_thu_tuc.sql

GO
PRINT N'6/6 Tạo hàm';
:r $(ThuMuc)\05_ham.sql

GO
PRINT N'Xong: CSDL BidaHub đã sẵn sàng.';
GO
