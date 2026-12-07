:setvar ThuMuc "."
:on error exit

SET QUOTED_IDENTIFIER ON;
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
