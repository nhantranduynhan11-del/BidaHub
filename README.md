# BidaHub – BTL2 Hệ cơ sở dữ liệu

Hệ thống quản lý quán bida BidaHub: cơ sở dữ liệu MS SQL Server và ứng dụng web Flask kết nối trực tiếp tới CSDL.

Nhóm 5 · Lớp L10 · GVHD: Dương Huỳnh Anh Đức

| Thành viên | Bảng phụ trách | Ràng buộc | Phần 2 (trigger, thủ tục, hàm) | Phần 3 (ứng dụng) |
|---|---|---|---|---|
| Trần Duy Nhân (nhóm trưởng) | `TAI_KHOAN`, `VAI_TRO`, `DUOC_CAP`, `NHAN_VIEN`, `NV_TOAN_THOI_GIAN`, `NV_BAN_THOI_GIAN` | RB1–RB3 | 2.2.1 Trigger 1 (RB1) | Khung ứng dụng, trang Nhân viên |
| Đào Huy Phong | `HANG_THANH_VIEN`, `KHACH_HANG`, `KHACH_HANG_SDT`, `HOI_VIEN` | RB15 | 2.1 Thêm/sửa/xóa `KHACH_HANG`; 2.3 `sp_TraCuuKhachHang` | Màn hình 3.1, 3.2 (Khách hàng) |
| Hoàng Phạm Tiến Thành | `KHU_VUC`, `LOAI_BAN`, `KHUNG_GIA`, `BAN`, `PHIEU_DAT_BAN`, `GIU_BAN` | RB4–RB6 | 2.4 `fn_DemBanTrong` | Màn hình 3.3 (Bàn trống) |
| Nguyễn Tiến Dũng | `DANH_MUC`, `MAT_HANG`, `PHIEN_CHOI`, `DOAN_SU_DUNG_BAN`, `DONG_GOI_MON` | RB7–RB10 | 2.4 `fn_DuBaoSoNgayTonKho` | |
| Phạm Phúc Khang | `NHA_CUNG_CAP`, `KHUYEN_MAI`, `PHIEU_NHAP`, `CHI_TIET_NHAP`, `HOA_DON`, `GIAO_DICH_THANH_TOAN` | RB11–RB14 | 2.2.2 Trigger 2 (`PHIEU_NHAP.TongTien`); 2.3 `sp_ThongKeDoanhThu` | Màn hình Doanh thu |

## 1. Công nghệ

| | |
|---|---|
| Hệ quản trị CSDL | MS SQL Server (Developer hoặc Express), collation `Vietnamese_CI_AS` |
| Ứng dụng | Web Flask (Python) + pyodbc + Bootstrap; gọi thẳng thủ tục và hàm, không dùng ORM |
| Cần cài | SQL Server, SSMS, Python 3, ODBC Driver 18 for SQL Server, Git |

## 2. Cấu trúc repo

```
BidaHub/
├── sql/
│   ├── chay_tat_ca.sql     # chạy một lần là dựng xong CSDL (gọi lần lượt 00 -> 05)
│   ├── 00_tao_csdl.sql     # xóa và tạo lại CSDL BidaHub
│   ├── 01_bang.sql         # 27 bảng: khóa chính, khóa ngoại, CHECK, UNIQUE (mục 1.1)
│   ├── 02_du_lieu.sql      # dữ liệu mẫu, mỗi bảng từ 5 dòng (mục 1.2)
│   ├── 03_trigger.sql      # 54 trigger cho RB1–RB15, gồm trigger 1 và trigger 2 (mục 1.1, 2.2)
│   ├── 04_thu_tuc.sql      # thủ tục mục 2.1, 2.3 và thủ tục phụ trợ ứng dụng
│   ├── 05_ham.sql          # hàm mục 2.4 và hàm thêm
│   ├── 98_kiem_thu.sql     # toàn bộ ca kiểm thử của nhóm (khoảng 160 ca)
│   └── 99_demo.sql         # kịch bản trình bày buổi báo cáo (29 ca theo mục 2.1–2.4)
├── app/
│   ├── app.py  db.py  ma_loi.py   # khung ứng dụng, kết nối CSDL, đổi mã lỗi thành câu thông báo
│   ├── routes/             # mỗi màn hình một file: nhan_vien, khach_hang, ban_trong, thong_ke
│   ├── templates/          # giao diện HTML (Jinja2 + Bootstrap)
│   └── static/
├── docs/
│   └── chu_ky_thu_tuc.md   # chữ ký thủ tục, hàm; danh sách trigger và mã lỗi
├── .env.example
└── requirements.txt        # flask, pyodbc, python-dotenv
```

Mỗi file SQL là một file hoàn chỉnh của cả nhóm. Bên trong chia mục theo yêu cầu (RB1 → RB15, mục 2.1 → 2.4), đầu mỗi mục ghi người viết.

## 3. Dựng CSDL và chạy ứng dụng

1. **Dựng CSDL** (xóa và tạo lại `BidaHub`):
   - Dòng lệnh, đứng trong thư mục `sql`: `sqlcmd -S .\SQLEXPRESS -E -C -f 65001 -i chay_tat_ca.sql`
   - Hoặc SSMS: mở `sql/chay_tat_ca.sql`, bật **Query > SQLCMD Mode**, sửa `ThuMuc` thành đường dẫn đầy đủ tới thư mục `sql` trên máy mình rồi F5.
2. **Cấu hình kết nối:** chép `.env.example` thành `.env` ở gốc repo, sửa `DB_SERVER` cho đúng máy mình (ví dụ `localhost\SQLEXPRESS`).
3. **Cài thư viện:** `pip install -r requirements.txt`
4. **Chạy ứng dụng:** đứng trong thư mục `app`, chạy `python -m flask --app app run --debug`, rồi mở http://127.0.0.1:5000.
5. **Kiểm thử và demo** (trong SSMS, sau khi dựng CSDL):
   - `sql/98_kiem_thu.sql`: chạy cả file để tự kiểm tra toàn bộ ràng buộc, thủ tục, hàm.
   - `sql/99_demo.sql`: kịch bản trình bày trên lớp; bôi đen từng khối giữa hai dòng `GO` rồi F5.
   - Mọi ca thay đổi dữ liệu đều nằm trong giao tác rồi ROLLBACK, nên chạy lại bao nhiêu lần dữ liệu mẫu cũng không đổi.

## 4. Đối chiếu yêu cầu BTL2

| Mục | Yêu cầu | Hiện thực | File | Người viết |
|---|---|---|---|---|
| 1.1 | Tạo bảng và ràng buộc | 27 bảng; ràng buộc kiểm được trên một dòng dùng CHECK, UNIQUE, NOT NULL; RB1–RB15 cần đối chiếu nhiều dòng dùng 54 trigger | `01_bang.sql`, `03_trigger.sql` | Cả nhóm |
| 1.2 | Dữ liệu mẫu có ý nghĩa, mỗi bảng ≥ 5 dòng | 268 dòng cho 27 bảng | `02_du_lieu.sql` | Cả nhóm |
| 2.1 | Thêm, sửa, xóa một bảng, có kiểm tra dữ liệu | `sp_ThemKhachHang`, `sp_SuaKhachHang`, `sp_XoaKhachHang` trên `KHACH_HANG` (mã lỗi 50202–50212) | `04_thu_tuc.sql` | Đào Huy Phong |
| 2.2.1 | Trigger kiểm tra ràng buộc nghiệp vụ | RB1: vai trò cấp đúng loại chủ tài khoản; tài khoản không thuộc đồng thời nhân viên và hội viên | `03_trigger.sql` | Trần Duy Nhân |
| 2.2.2 | Trigger tính thuộc tính dẫn xuất | `PHIEU_NHAP.TongTien` = tổng `SoLuongNhap * DonGiaNhap` của các dòng nhập | `03_trigger.sql` | Phạm Phúc Khang |
| 2.3 | Thủ tục truy vấn từ 2 bảng, có WHERE, ORDER BY | `sp_TraCuuKhachHang` (4 bảng) | `04_thu_tuc.sql` | Đào Huy Phong |
| 2.3 | Thủ tục có hàm tổng hợp, GROUP BY, HAVING | `sp_ThongKeDoanhThu` (3 bảng) | `04_thu_tuc.sql` | Phạm Phúc Khang |
| 2.4 | Hàm có IF/vòng lặp, con trỏ, truy vấn, kiểm tra tham số | `fn_DuBaoSoNgayTonKho` | `05_ham.sql` | Nguyễn Tiến Dũng |
| 2.4 | Hàm thứ hai | `fn_DemBanTrong` | `05_ham.sql` | Hoàng Phạm Tiến Thành |
| 3.1 | Màn hình thêm, sửa, xóa gọi thủ tục 2.1 | `/khach-hang/them`, `/khach-hang/sua/<mã>`, nút Xóa | `app/routes/khach_hang.py` | Đào Huy Phong |
| 3.2 | Danh sách gọi thủ tục 2.3, tìm kiếm, sắp xếp, sửa, xóa | `/khach-hang/` | `app/routes/khach_hang.py` | Đào Huy Phong |
| 3.3 | Màn hình cho một thủ tục 2.3 hoặc hàm 2.4 | `/ban-trong/` (`fn_DemBanTrong`); `/thong-ke/` (`sp_ThongKeDoanhThu`) | `app/routes/ban_trong.py`, `thong_ke.py` | Hoàng Phạm Tiến Thành, Phạm Phúc Khang |

## 5. Quy ước

- **Tên:** giữ nguyên tên bảng và cột của BTL1. Thủ tục bắt đầu bằng `sp_`, hàm bằng `fn_`, trigger theo mẫu `trg_<BẢNG>_RB<x>_<NộiDung>`.
- **Tiếng Việt:** cột chữ dùng `NVARCHAR`, chuỗi luôn có tiền tố `N'...'`, file lưu UTF-8.
- **Báo lỗi:** thủ tục và trigger dùng `THROW <mã>, N'<câu nói rõ sai ở đâu>', 1`. Dải mã: Nhân 50100–50199, Phong 50200–50299, Thành 50300–50399, Dũng 50400–50499, Khang 50500–50599. Trigger không viết ROLLBACK; người gọi tự ROLLBACK trong CATCH.
- **Hàm** không dùng được `THROW` nên trả mã âm; `app/ma_loi.py` đổi mã âm thành câu thông báo.
- **Ràng buộc:** kiểm được trong `CREATE TABLE` (CHECK, UNIQUE, NOT NULL) thì đặt ở `01_bang.sql`, không dùng trigger.
- **Ứng dụng:** Python không tự viết `SELECT`, `INSERT`, `UPDATE`, `DELETE`; mọi thao tác dữ liệu đi qua thủ tục hoặc hàm (`db.goi_thu_tuc`, `db.goi_ham`).
- Chi tiết tham số, kết quả trả về và mã lỗi của từng thủ tục, hàm, trigger: `docs/chu_ky_thu_tuc.md`.
