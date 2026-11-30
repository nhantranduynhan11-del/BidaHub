-- ============================================================================
-- sql/00_tao_csdl.sql: xóa (nếu có) rồi tạo lại CSDL BidaHub, collation Vietnamese_CI_AS.
-- CHÚ Ý: chạy file này là mất toàn bộ dữ liệu đang có trong BidaHub.
-- Người viết: Trần Duy Nhân.
-- ============================================================================
USE master;
GO

-- DROP and RECREATE the 'BidaHub' DATABASE
IF DB_ID('BidaHub') IS NOT NULL
BEGIN
	ALTER DATABASE BidaHub SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
	DROP DATABASE BidaHub
END;
GO

-- CREATE the BidaHub DATABASE
CREATE DATABASE BidaHub COLLATE Vietnamese_CI_AS;
GO

USE BidaHub;
GO
