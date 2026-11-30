def _lay_khach_hang(ma_kh):
    """Lấy thông tin một khách hàng theo MaKH thông qua thủ tục sp_TraCuuKhachHang."""
    ds = db.goi_thu_tuc("sp_TraCuuKhachHang", (None, None, None, None, "MaKH", "ASC"))
    for dong in ds:
        if dong.get("MaKH") == ma_kh:
            return dong
    return None
