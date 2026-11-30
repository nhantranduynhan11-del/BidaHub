@bp.route("/")
def danh_sach():
    """Màn hình 3.2: Danh sách khách hàng có tìm kiếm, lọc và sắp xếp."""
    tu_khoa = request.args.get("tu_khoa", "").strip()
    gioi_tinh = request.args.get("gioi_tinh", "").strip()
    if gioi_tinh not in GIOI_TINH:
        gioi_tinh = ""

    loai_khach = request.args.get("loai_khach", "").strip()
    if loai_khach not in {ma for ma, _ in LOAI_KHACH}:
        loai_khach = ""

    ma_hang_str = request.args.get("ma_hang", "").strip()
    ma_hang = int(ma_hang_str) if ma_hang_str.isdigit() else None
    if ma_hang not in {ma for ma, _ in HANG_THANH_VIEN}:
        ma_hang = None

    sap_xep = request.args.get("sap_xep", "MaKH")
    if sap_xep not in COT_SAP_XEP:
        sap_xep = "MaKH"
    chieu = "giam" if request.args.get("chieu") == "giam" else "tang"

    ds = []
    try:
        ds = db.goi_thu_tuc("sp_TraCuuKhachHang", (
            tu_khoa or None,
            gioi_tinh or None,
            loai_khach or None,
            ma_hang,
            sap_xep,
            "DESC" if chieu == "giam" else "ASC",
        ))
    except db.LoiNghiepVu as e:
        flash(e.thong_bao, "danger")

    return render_template(
        "khach_hang/danh_sach.html",
        ds=ds,
        tu_khoa=tu_khoa,
        gioi_tinh=gioi_tinh,
        loai_khach=loai_khach,
        ma_hang=ma_hang or "",
        sap_xep=sap_xep,
        chieu=chieu,
        GIOI_TINH=GIOI_TINH,
        LOAI_KHACH=LOAI_KHACH,
        HANG_THANH_VIEN=HANG_THANH_VIEN,
    )
