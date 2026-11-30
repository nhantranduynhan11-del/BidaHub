@bp.route("/xoa/<int:ma_kh>", methods=["POST"])
def xoa(ma_kh):
    """Màn hình 3.1: Xóa khách hàng qua sp_XoaKhachHang."""
    try:
        db.goi_thu_tuc("sp_XoaKhachHang", (ma_kh,), ghi=True)
        flash(f"Đã xóa khách hàng #{ma_kh} thành công.", "success")
    except db.LoiNghiepVu as e:
        flash(e.thong_bao, "danger")
    return redirect(url_for("khach_hang.danh_sach"))
