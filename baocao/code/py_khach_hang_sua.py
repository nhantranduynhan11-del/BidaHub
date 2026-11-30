@bp.route("/sua/<int:ma_kh>", methods=["GET", "POST"])
def sua(ma_kh):
    """Màn hình 3.1: Cập nhật khách hàng qua sp_SuaKhachHang."""
    try:
        thong_tin_goc = _lay_khach_hang(ma_kh)
    except db.LoiNghiepVu as e:
        flash(e.thong_bao, "danger")
        return redirect(url_for("khach_hang.danh_sach"))

    if not thong_tin_goc:
        flash(f"Không tìm thấy khách hàng mã #{ma_kh}.", "warning")
        return redirect(url_for("khach_hang.danh_sach"))

    if request.method == "POST":
        dl, ds_loi = _kiem_tra_form(request.form)
        if ds_loi:
            for cau_loi in ds_loi:
                flash(cau_loi, "warning")
            return render_template(
                "khach_hang/form.html",
                che_do="sua",
                ma_kh=ma_kh,
                du_lieu=request.form,
                thong_tin_goc=thong_tin_goc,
                GIOI_TINH=GIOI_TINH,
            )

        try:
            db.goi_thu_tuc(
                "sp_SuaKhachHang",
                (ma_kh, dl["ho"], dl["ten_dem"], dl["ten"], dl["ngay_sinh"], dl["gioi_tinh"], dl["so_dien_thoai"]),
                ghi=True,
            )
            flash(f"Đã cập nhật thông tin khách hàng #{ma_kh}.", "success")
            return redirect(url_for("khach_hang.danh_sach"))
        except db.LoiNghiepVu as e:
            flash(e.thong_bao, "danger")
            return render_template(
                "khach_hang/form.html",
                che_do="sua",
                ma_kh=ma_kh,
                du_lieu=request.form,
                thong_tin_goc=thong_tin_goc,
                GIOI_TINH=GIOI_TINH,
            )

    ngay_sinh_val = ""
    if thong_tin_goc.get("NgaySinh"):
        ns = thong_tin_goc["NgaySinh"]
        ngay_sinh_val = ns.strftime("%Y-%m-%d") if hasattr(ns, "strftime") else str(ns)[:10]

    sdt_chinh = thong_tin_goc.get("SoDienThoaiChinh") or ""
    if not sdt_chinh and thong_tin_goc.get("SoDienThoai") and thong_tin_goc["SoDienThoai"] != "Chưa có":
        sdt_chinh = thong_tin_goc["SoDienThoai"].split(",")[0].strip()

    du_lieu = {
        "ho": thong_tin_goc.get("Ho") or "",
        "ten_dem": thong_tin_goc.get("TenDem") or "",
        "ten": thong_tin_goc.get("Ten") or "",
        "ngay_sinh": ngay_sinh_val,
        "gioi_tinh": thong_tin_goc.get("GioiTinh") or "",
        "so_dien_thoai": sdt_chinh,
    }
    return render_template(
        "khach_hang/form.html",
        che_do="sua",
        ma_kh=ma_kh,
        du_lieu=du_lieu,
        thong_tin_goc=thong_tin_goc,
        GIOI_TINH=GIOI_TINH,
    )
