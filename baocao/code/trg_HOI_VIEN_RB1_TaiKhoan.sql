CREATE OR ALTER TRIGGER dbo.trg_HOI_VIEN_RB1_TaiKhoan
ON dbo.HOI_VIEN
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted) AND NOT UPDATE(MaTK) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN dbo.NHAN_VIEN AS nv ON nv.MaTK = i.MaTK)
        THROW 50106, N'RB1 (HOI_VIEN.MaTK): Tài khoản này đã thuộc về một nhân viên, không gán cho hội viên được.', 1;

    -- deleted chứa tài khoản cũ bị tách khỏi hội viên (đổi MaTK, gỡ MaTK hoặc xóa hội viên)
    IF EXISTS (SELECT 1
               FROM dbo.v_VaiTroSaiChu AS v
               WHERE v.MaTK IN (SELECT MaTK FROM inserted UNION SELECT MaTK FROM deleted))
        THROW 50112, N'RB1 (HOI_VIEN.MaTK): Sau thao tác này có tài khoản mang vai trò không hợp với chủ tài khoản; hãy gỡ vai trò trước.', 1;
END;
GO
