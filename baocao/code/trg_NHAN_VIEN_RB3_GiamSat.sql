CREATE OR ALTER TRIGGER dbo.trg_NHAN_VIEN_RB3_GiamSat
ON dbo.NHAN_VIEN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT (UPDATE(MaNVGiamSat) OR UPDATE(ChucVu)) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.NHAN_VIEN AS gs ON gs.MaNV = i.MaNVGiamSat
               WHERE gs.ChucVu <> N'Quản lý')
        THROW 50108, N'RB3 (NHAN_VIEN.MaNVGiamSat): Người giám sát phải có chức vụ Quản lý.', 1;

    -- Người vừa bị hạ chức vụ không còn là Quản lý mà cấp dưới vẫn trỏ tới (cấp dưới không nằm trong inserted)
    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.NHAN_VIEN AS cd ON cd.MaNVGiamSat = i.MaNV
               WHERE i.ChucVu <> N'Quản lý')
        THROW 50109, N'RB3 (NHAN_VIEN.ChucVu): Nhân viên đang giám sát người khác phải giữ chức vụ Quản lý.', 1;

    -- Leo ngược dây giám sát từ mỗi dòng vừa ghi: gặp lại chính nó, hoặc đi đủ @SoNV bước mà chưa tới
    -- đỉnh (dây không vòng chỉ dài tối đa @SoNV - 1 bước), thì có vòng. CTE không đặt được trong IF EXISTS
    -- nên ghi kết quả vào biến @CoVong.
    DECLARE @SoNV INT = (SELECT COUNT(*) FROM dbo.NHAN_VIEN), @CoVong BIT = 0;

    WITH Chuoi AS (
        SELECT i.MaNV AS Goc, i.MaNVGiamSat AS Cur, 1 AS Buoc
        FROM inserted AS i
        WHERE i.MaNVGiamSat IS NOT NULL
        UNION ALL
        SELECT c.Goc, nv.MaNVGiamSat, c.Buoc + 1
        FROM Chuoi AS c
        JOIN dbo.NHAN_VIEN AS nv ON nv.MaNV = c.Cur
        WHERE nv.MaNVGiamSat IS NOT NULL AND c.Cur <> c.Goc AND c.Buoc < @SoNV
    )
    SELECT @CoVong = 1
    FROM Chuoi
    WHERE Cur = Goc OR Buoc >= @SoNV
    OPTION (MAXRECURSION 0);

    IF @CoVong = 1
        THROW 50110, N'RB3 (NHAN_VIEN.MaNVGiamSat): Quan hệ giám sát không được tạo thành vòng lặp.', 1;
END;
GO
