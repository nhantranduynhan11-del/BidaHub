@bp.route("/them", methods=["GET", "POST"])
def them():
    """Màn hình 3.1: Thêm mới khách hàng qua sp_ThemKhachHang."""
    if request.method == "POST":
        dl, ds_loi = _kiem_tra_form(request.form)
        if ds_loi:
            for cau_loi in ds_loi:
                flash(cau_loi, "warning")
            return render_template(
                "khach_hang/form.html",
                che_do="them",
                du_lieu=request.form,
                GIOI_TINH=GIOI_TINH,
            )

        try:
            ket_qua = db.goi_thu_tuc(
                "sp_ThemKhachHang",
                (dl["ho"], dl["ten_dem"], dl["ten"], dl["ngay_sinh"], dl["gioi_tinh"], dl["so_dien_thoai"]),
                ghi=True,
            )
            ma_moi = ket_qua[0]["MaKH"] if ket_qua and "MaKH" in ket_qua[0] else ""
            nhan_ma = f" (mã #{ma_moi})" if ma_moi != "" else ""
            flash(f"Đã thêm khách hàng mới thành công{nhan_ma}.", "success")
            return redirect(url_for("khach_hang.danh_sach"))
        except db.LoiNghiepVu as e:
            flash(e.thong_bao, "danger")
            return render_template(
                "khach_hang/form.html",
                che_do="them",
                du_lieu=request.form,
                GIOI_TINH=GIOI_TINH,
            )

    return render_template(
        "khach_hang/form.html",
        che_do="them",
        du_lieu={},
        GIOI_TINH=GIOI_TINH,
    )
