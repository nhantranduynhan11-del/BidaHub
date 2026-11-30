@app.route("/")
def trang_chu():
    """Trang chủ kiêm kiểm tra kết nối: gọi một thủ tục thử và báo kết quả."""
    try:
        so_nhan_vien = len(db.goi_thu_tuc("sp_DanhSachNhanVien"))
        loi = None
    except db.LoiNghiepVu as e:
        so_nhan_vien, loi = None, e.thong_bao
    return render_template("trang_chu.html", so_nhan_vien=so_nhan_vien, loi=loi)
