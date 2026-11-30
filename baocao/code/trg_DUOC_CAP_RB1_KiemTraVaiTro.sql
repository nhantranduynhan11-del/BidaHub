CREATE OR ALTER TRIGGER dbo.trg_DUOC_CAP_RB1_KiemTraVaiTro
ON dbo.DUOC_CAP
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT (UPDATE(MaTK) OR UPDATE(MaVaiTro)) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.VAI_TRO AS vt ON vt.MaVaiTro = i.MaVaiTro
               WHERE vt.TenVaiTro = N'Quản lý'
                 AND NOT EXISTS (SELECT 1 FROM dbo.NHAN_VIEN AS nv
                                 WHERE nv.MaTK = i.MaTK AND nv.ChucVu = N'Quản lý'))
        THROW 50101, N'RB1 (DUOC_CAP.MaVaiTro): Vai trò Quản lý chỉ được cấp cho tài khoản của nhân viên có chức vụ Quản lý.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.VAI_TRO AS vt ON vt.MaVaiTro = i.MaVaiTro
               WHERE vt.TenVaiTro = N'Hội viên'
                 AND NOT EXISTS (SELECT 1 FROM dbo.HOI_VIEN AS hv WHERE hv.MaTK = i.MaTK))
        THROW 50102, N'RB1 (DUOC_CAP.MaVaiTro): Vai trò Hội viên chỉ được cấp cho tài khoản của hội viên.', 1;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.VAI_TRO AS vt ON vt.MaVaiTro = i.MaVaiTro
               WHERE vt.TenVaiTro NOT IN (N'Quản lý', N'Hội viên')
                 AND NOT EXISTS (SELECT 1 FROM dbo.NHAN_VIEN AS nv WHERE nv.MaTK = i.MaTK))
        THROW 50103, N'RB1 (DUOC_CAP.MaVaiTro): Vai trò Thu ngân, Phục vụ, Pha chế, Thủ kho chỉ được cấp cho tài khoản của nhân viên.', 1;
END;
GO
