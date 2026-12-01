# BidaHub – BTL2 Hệ cơ sở dữ liệu

Hệ thống quản lý quán bida BidaHub: cơ sở dữ liệu MS SQL Server và ứng dụng web Flask kết nối trực tiếp tới CSDL.

Nhóm 5 · Lớp L10 · GVHD: Dương Huỳnh Anh Đức

| Thành viên | Bảng (tạo bảng, dữ liệu mẫu) | Phần 2 (thủ tục, trigger, hàm) | Phần 3 (ứng dụng) |
|---|---|---|---|
| Trần Duy Nhân (nhóm trưởng) | `TAI_KHOAN`, `VAI_TRO`, `DUOC_CAP`, `NHAN_VIEN`, `NV_TOAN_THOI_GIAN`, `NV_BAN_THOI_GIAN` | 2.2 Trigger 1 (RB1) | |
| Đào Huy Phong | `HANG_THANH_VIEN`, `KHACH_HANG`, `KHACH_HANG_SDT`, `HOI_VIEN` | 2.1 Thêm, sửa, xóa `KHACH_HANG`; 2.3 `sp_TraCuuKhachHang` | 3.1, 3.2 (Khách hàng) |
| Hoàng Phạm Tiến Thành | `KHU_VUC`, `LOAI_BAN`, `KHUNG_GIA`, `BAN`, `PHIEU_DAT_BAN`, `GIU_BAN` | 2.4 `fn_DemBanTrong` | 3.3 (Bàn trống) |
| Nguyễn Tiến Dũng | `DANH_MUC`, `MAT_HANG`, `PHIEN_CHOI`, `DOAN_SU_DUNG_BAN`, `DONG_GOI_MON` | 2.4 `fn_DuBaoSoNgayTonKho` | |
| Phạm Phúc Khang | `NHA_CUNG_CAP`, `KHUYEN_MAI`, `PHIEU_NHAP`, `CHI_TIET_NHAP`, `HOA_DON`, `GIAO_DICH_THANH_TOAN` | 2.2 Trigger 2 (`PHIEU_NHAP.TongTien`); 2.3 `sp_ThongKeDoanhThu` | 3.3 (Doanh thu) |

## Công nghệ

| | |
|---|---|
| Hệ quản trị CSDL | MS SQL Server (Developer hoặc Express), collation `Vietnamese_CI_AS` |
| Ứng dụng | Web Flask (Python) + pyodbc + Bootstrap; gọi thẳng thủ tục và hàm, không dùng ORM |
| Cần cài | SQL Server, SSMS, Python 3, ODBC Driver 18 for SQL Server, Git |

## Cấu trúc

```
BidaHub/
├── sql/
│   ├── chay_tat_ca.sql     # chạy một lần là dựng xong CSDL (gọi lần lượt 00 -> 05)
│   ├── 00_tao_csdl.sql     # xóa và tạo lại CSDL BidaHub
│   ├── 01_bang.sql         # 27 bảng: khóa chính, khóa ngoại, CHECK, UNIQUE
│   ├── 02_du_lieu.sql      # dữ liệu mẫu, mỗi bảng từ 5 dòng
│   ├── 03_trigger.sql      # trigger 1 (RB1) và trigger 2 (PHIEU_NHAP.TongTien)
│   ├── 04_thu_tuc.sql      # thủ tục thêm, sửa, xóa khách hàng; hai thủ tục truy vấn; hai thủ tục của màn hình Bàn trống
│   ├── 05_ham.sql          # fn_DuBaoSoNgayTonKho, fn_DemBanTrong
│   └── 99_demo.sql         # các câu lệnh minh họa mục 2.1 đến 2.4
├── app/
│   ├── app.py  db.py  ma_loi.py   # ứng dụng, kết nối CSDL, đổi mã lỗi thành câu thông báo
│   ├── routes/             # mỗi màn hình một file: khach_hang, ban_trong, thong_ke
│   ├── templates/          # giao diện HTML (Jinja2 + Bootstrap)
│   └── static/
├── .env.example
└── requirements.txt        # flask, pyodbc, python-dotenv
```

## Dựng CSDL và chạy ứng dụng

1. **Dựng CSDL** (xóa và tạo lại `BidaHub`):
   - Dòng lệnh, đứng trong thư mục `sql`: `sqlcmd -S .\SQLEXPRESS -E -C -f 65001 -i chay_tat_ca.sql`
   - Hoặc SSMS: mở `sql/chay_tat_ca.sql`, bật **Query > SQLCMD Mode**, sửa `ThuMuc` thành đường dẫn đầy đủ tới thư mục `sql` trên máy mình rồi F5.
2. **Cấu hình kết nối:** chép `.env.example` thành `.env` ở gốc repo, sửa `DB_SERVER` cho đúng máy mình (ví dụ `localhost\SQLEXPRESS`).
3. **Cài thư viện:** `pip install -r requirements.txt`
4. **Chạy ứng dụng:** đứng trong thư mục `app`, chạy `python -m flask --app app run --debug`, rồi mở http://127.0.0.1:5000.
5. **Câu lệnh minh họa** (trong SSMS, sau khi dựng CSDL): mở `sql/99_demo.sql`, chạy khối đầu file (tạo hai thủ tục tạm `#Loi`, `#KiemTra`), rồi bôi đen từng khối theo số ca và F5. Mỗi ca thay đổi dữ liệu nằm trong giao tác rồi ROLLBACK, nên chạy lại bao nhiêu lần dữ liệu mẫu cũng không đổi.

## Quy ước

- **Tên:** giữ nguyên tên bảng và cột của BTL1. Thủ tục bắt đầu bằng `sp_`, hàm bằng `fn_`, trigger theo mẫu `trg_<BẢNG>_RB<x>_<NộiDung>`.
- **Tiếng Việt:** cột chữ dùng `NVARCHAR`, chuỗi luôn có tiền tố `N'...'`, file lưu UTF-8.
- **Báo lỗi:** thủ tục và trigger dùng `THROW <mã>, N'<câu nói rõ sai ở đâu>', 1`. Mã lỗi: 50001–50011 (thủ tục thêm, sửa, xóa khách hàng), 50101–50108 (trigger 1), 50201 (trigger 2), 50301–50302 (`sp_ThongKeDoanhThu`), 50401–50402 (màn hình Bàn trống), 50501–50502 (nạp dữ liệu). Trigger không viết ROLLBACK; người gọi tự ROLLBACK trong CATCH.
- **Hàm** không dùng được `THROW` nên trả mã âm; `app/ma_loi.py` đổi mã âm thành câu thông báo.
- **Ràng buộc:** kiểm được trong `CREATE TABLE` (CHECK, UNIQUE, NOT NULL) thì đặt ở `01_bang.sql`, không dùng trigger.
- **Ứng dụng:** Python không tự viết `SELECT`, `INSERT`, `UPDATE`, `DELETE`; mọi thao tác dữ liệu đi qua thủ tục hoặc hàm (`db.goi_thu_tuc`, `db.goi_ham`).
