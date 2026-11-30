def _lay_ds_loai_ban():
    """Lấy danh sách loại bàn qua sp_DanhSachLoaiBan; rơi về danh sách mặc định nếu thiếu thủ tục."""
    try:
        ds = db.goi_thu_tuc("sp_DanhSachLoaiBan")
        if ds:
            return ds
    except db.LoiNghiepVu as e:
        if "sp_DanhSachLoaiBan" not in e.thong_bao:
            flash(e.thong_bao, "danger")
    return LOAI_BAN_MAC_DINH
