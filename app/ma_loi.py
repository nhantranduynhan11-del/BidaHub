"""Đổi mã lỗi của SQL Server thành câu thông báo tiếng Việt cho người dùng."""
import re

# 1) Mã âm do hàm trả về. Khóa ngoài là tên hàm vì mỗi hàm tự đặt nghĩa cho mã âm của nó.
#    Thành thêm fn_DemBanTrong, Dũng thêm fn_DuBaoSoNgayTonKho, đúng theo bảng mã trong docs/chu_ky_thu_tuc.md.
MA_AM = {
    "fn_DemBanTrong": {
        -1: "Thời gian không hợp lệ: giờ kết thúc phải sau giờ bắt đầu.",
        -2: "Không tìm thấy loại bàn cần tra cứu.",
    },
    "fn_DuBaoSoNgayTonKho": {
        -1: "Không tìm thấy mặt hàng cần dự báo",
        -2: "Số ngày xét phải từ 1 đến 365",
        -3: "Mặt hàng đã ngừng bán nên không dự báo tồn kho",
        -4: "Mặt hàng chưa bán được trong kỳ xét nên chưa dự báo được",
    },
}

# 2) Vi phạm CHECK / UNIQUE / FOREIGN KEY: tra theo tên ràng buộc (hoặc tên unique index).
#    Mỗi người thêm tên ràng buộc trong file bảng của mình.
RANG_BUOC = {
    "UQ_TaiKhoan_TenDangNhap": "Tên đăng nhập đã tồn tại (không phân biệt chữ hoa, chữ thường)",
    "UQ_TaiKhoan_Email": "Email đã được dùng cho tài khoản khác",
    "CK_TaiKhoan_TenDangNhap": "Tên đăng nhập phải có ít nhất 6 ký tự và không chứa khoảng trắng",
    "CK_TaiKhoan_MatKhauBam": "Mật khẩu phải được lưu dưới dạng mã băm SHA-256 (64 ký tự hex)",
    "CK_TaiKhoan_Email": "Email không đúng định dạng (ví dụ: ten@congty.vn)",
    "UQ_NhanVien_MaTK": "Tài khoản này đã thuộc về một nhân viên khác",
    "CK_NhanVien_SoDienThoai": "Số điện thoại phải gồm 10 số và bắt đầu bằng 0",
    "CK_NhanVien_Du18Tuoi": "Nhân viên phải đủ 18 tuổi tại ngày vào làm",
    "CK_NhanVien_KhongTuGiamSat": "Nhân viên không thể tự giám sát chính mình",
    # Phong (HANG_THANH_VIEN, KHACH_HANG, KHACH_HANG_SDT, HOI_VIEN)
    "UQ_HangThanhVien_DiemToiThieu": "Điểm tối thiểu của hạng thành viên đã tồn tại",
    "CK_HangThanhVien_DiemToiThieu": "Điểm tối thiểu của hạng thành viên không được âm",
    "CK_HangThanhVien_PhanTramGiamGia": "Phần trăm giảm giá của hạng phải nằm trong khoảng từ 0 đến 100",
    "CK_KhachHang_GioiTinh": "Giới tính chỉ nhận Nam, Nữ hoặc Khác",
    "CK_KhachHangSDT_SoDienThoai": "Số điện thoại phải gồm 10 chữ số và bắt đầu bằng 0",
    "CK_HoiVien_DiemTichLuy": "Điểm tích lũy của hội viên không được âm",
    "UQ_HoiVien_MaTK": "Tài khoản này đã thuộc về một hội viên khác",
    # Thành (KHU_VUC, LOAI_BAN, KHUNG_GIA, BAN, PHIEU_DAT_BAN)
    "UQ_KhuVuc_Ten": "Tên khu vực đã tồn tại",
    "CK_KhuVuc_Ten": "Tên khu vực không được để trống",
    "UQ_LoaiBan_Ten": "Tên loại bàn đã tồn tại",
    "CK_LoaiBan_Ten": "Tên loại bàn không được để trống",
    "CK_KhungGia_SoThuTu": "Số thứ tự khung giá phải lớn hơn 0",
    "CK_KhungGia_LoaiNgay": "Loại ngày áp dụng chỉ nhận 'Ngày thường', 'Cuối tuần' hoặc 'Ngày lễ'",
    "CK_KhungGia_Gio": "Giờ kết thúc của khung giá phải sau giờ bắt đầu",
    "CK_KhungGia_DonGia": "Đơn giá mỗi giờ của khung giá phải lớn hơn 0",
    "UQ_Ban_TenBan": "Tên bàn đã tồn tại",
    "CK_Ban_SucChua": "Sức chứa đề xuất của bàn phải lớn hơn 0",
    "CK_Ban_TrangThai": "Trạng thái bàn không hợp lệ",
    "CK_PhieuDatBan_GioDuKien": "Giờ kết thúc dự kiến phải sau giờ bắt đầu dự kiến",
    "CK_PhieuDatBan_SoNguoi": "Số người đặt bàn phải lớn hơn 0",
    "CK_PhieuDatBan_Kenh": "Kênh tiếp nhận chỉ nhận 'Tại quầy', 'Điện thoại', 'Mạng xã hội' hoặc 'Ứng dụng'",
    "CK_PhieuDatBan_TrangThai": "Trạng thái phiếu đặt bàn không hợp lệ",
    "UQ_DanhMuc_Ten": "Tên danh mục đã tồn tại",
    "CK_MatHang_DonGia": "Đơn giá niêm yết phải lớn hơn 0",
    "CK_MatHang_TrangThai": "Trạng thái kinh doanh chỉ nhận 'Đang bán' hoặc 'Ngừng bán'",
    "CK_MatHang_SoLuongTon": "Số lượng tồn không được âm",
    "CK_PhienChoi_TrangThai": "Trạng thái phiên chỉ nhận 'Đang chơi', 'Đã kết thúc' hoặc 'Đã thanh toán'",
    "CK_PhienChoi_ThoiGian": "Giờ kết thúc của phiên phải sau giờ bắt đầu",
    "CK_PhienChoi_KetThucTheoTrangThai": "Phiên đang chơi chưa có giờ kết thúc; phiên đã kết thúc phải có giờ kết thúc",
    "UQ_PhienChoi_MaDatBan": "Phiếu đặt bàn này đã được chuyển thành một phiên khác",
    "CK_DoanSuDungBan_SoThuTu": "Số thứ tự đoạn phải lớn hơn 0",
    "CK_DoanSuDungBan_ThoiGian": "Giờ kết thúc đoạn sử dụng bàn phải sau giờ bắt đầu",
    "CK_DoanSuDungBan_DonGia": "Đơn giá áp dụng phải lớn hơn 0",
    "UQ_DoanSuDungBan_BanDangDung": "Bàn đang có khách chơi, không mở thêm đoạn sử dụng trên bàn này",
    "CK_DongGoiMon_SoThuTu": "Số thứ tự dòng gọi món phải lớn hơn 0",
    "CK_DongGoiMon_SoLuong": "Số lượng gọi phải là số nguyên dương",
    "CK_DongGoiMon_DonGia": "Đơn giá tại thời điểm gọi phải lớn hơn 0",
    "CK_DongGoiMon_TrangThai": "Trạng thái phục vụ chỉ nhận 'Chờ chế biến', 'Đã phục vụ' hoặc 'Đã hủy'",
}

# 3) Mã lỗi chung của hệ thống khi không biết tên ràng buộc.
MA_HE_THONG = {
    547: "Dữ liệu vi phạm ràng buộc hoặc đang được bảng khác tham chiếu",
    515: "Thiếu giá trị bắt buộc",
    2601: "Giá trị bị trùng, không được lặp lại",
    2627: "Giá trị bị trùng, không được lặp lại",
    8152: "Chuỗi nhập vào quá dài",
    245: "Giá trị nhập vào không đúng kiểu dữ liệu",
    8114: "Giá trị nhập vào không đúng kiểu dữ liệu",
}

_TEN_RANG_BUOC = re.compile(r"(?:constraint|index) [\"']([^\"']+)[\"']")


def dich_ma_am(ten_ham, ma):
    return MA_AM.get(ten_ham, {}).get(ma, f"Hàm {ten_ham} trả về mã lỗi {ma}")


def dich_he_thong(ma, thong_diep):
    m = _TEN_RANG_BUOC.search(thong_diep)
    ten = m.group(1) if m else None
    if ten in RANG_BUOC:
        return RANG_BUOC[ten]
    chung = MA_HE_THONG.get(ma)
    if chung:
        return f"{chung} ({ten})" if ten else chung
    return thong_diep


def dich_ket_noi(chuoi_loi):
    return ("Không kết nối được tới SQL Server. Hãy kiểm tra dịch vụ SQL Server đang chạy "
            f"và DB_SERVER trong file .env. Chi tiết: {chuoi_loi[:200]}")
