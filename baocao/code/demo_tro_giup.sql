CREATE OR ALTER PROCEDURE #Loi @Ca NVARCHAR(200), @MaMongDoi INT
AS
    PRINT CONCAT(CASE WHEN ERROR_NUMBER() = @MaMongDoi THEN N'  ĐẠT        ' ELSE N'  KHÔNG ĐẠT  ' END,
                 @Ca, N'  ->  ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
GO
-- In kết quả một ca hợp lệ
CREATE OR ALTER PROCEDURE #KiemTra @Ca NVARCHAR(200), @Dat BIT, @ChiTiet NVARCHAR(400)
AS
    PRINT CONCAT(CASE WHEN @Dat = 1 THEN N'  ĐẠT        ' ELSE N'  KHÔNG ĐẠT  ' END, @Ca, N'  ->  ', @ChiTiet);
GO
