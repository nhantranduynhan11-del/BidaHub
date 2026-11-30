# Báo cáo BTL2 (LaTeX)

Khung theo mẫu "BÁO CÁO BTL SỐ 2 MÔN HỆ CSDL". Biên dịch bằng **XeLaTeX** (Overleaf: Menu > Compiler > XeLaTeX, Main document `main.tex`).

## Cách làm

- Mỗi người **chỉ sửa thư mục mang tên mình** (`nhan/`, `phong/`, `thanh/`, `dung/`, `khang/`); ảnh lưu vào `<tên>/hinh/` đúng tên ghi trong `\anh{...}` là tự hiện.
- Chữ đỏ `[Cần viết: ...]` là chỗ phải viết; khung đỏ là ảnh cần chụp. Viết xong thì xóa lệnh `\canviet{...}`.
- Code đã chèn sẵn dạng chữ từ `code/` (mẫu bắt buộc code là TEXT). Không chép tay code; khi SQL hoặc app thay đổi thì chạy `python tach_code.py` trong thư mục này.
- Ảnh SSMS: dựng CSDL bằng `sql/chay_tat_ca.sql`, ca thử lấy trong `sql/99_demo.sql`.

## Phân công

| Người | File |
|---|---|
| Trần Duy Nhân | `bia`, `1_1_bang`, `1_2_du_lieu`, `2_2a_trigger1`, `3_1_cong_nghe`, `bang_ke`, `danh_gia`; ghép báo cáo |
| Đào Huy Phong | `1_1_bang`, `1_2_du_lieu`, `2_1_thu_tuc`, `2_3a_thu_tuc1`, `3_2_man_hinh` (màn hình 1, 2), `4_phan_them` |
| Hoàng Phạm Tiến Thành | `1_1_bang`, `1_2_du_lieu`, `2_4b_ham2`, `3_2_man_hinh` (màn hình 3), `4_phan_them` |
| Nguyễn Tiến Dũng | `1_1_bang`, `1_2_du_lieu`, `2_4a_ham1`, `phu_luc` (ERD, bảng thay đổi so với BTL1) |
| Phạm Phúc Khang | `1_1_bang`, `1_2_du_lieu`, `2_2b_trigger2`, `2_3b_thu_tuc2`, `3_2_man_hinh` (màn hình 4) |

Hạn: mỗi người xong phần mình tối thứ Sáu 4/12; Nhân ghép thứ Bảy 5/12 (kiểm tra lại hạn nộp LMS).
