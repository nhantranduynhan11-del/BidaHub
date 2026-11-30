@bp.route("/", methods=["GET"])
def kiem_tra():
    """Màn hình 3.3: Chọn loại bàn, giờ bắt đầu, giờ kết thúc -> gọi fn_DemBanTrong."""
    ds_loai_ban = _lay_ds_loai_ban()

    ma_loai_ban = request.args.get("ma_loai_ban", "").strip()
    gio_bat_dau = request.args.get("gio_bat_dau", "").strip()
    gio_ket_thuc = request.args.get("gio_ket_thuc", "").strip()

    da_tim = any(k in request.args for k in ("ma_loai_ban", "gio_bat_dau", "gio_ket_thuc"))
    so_ban_trong = None
    ds_chi_tiet = []
    ten_loai_chon = ""
    bat_dau_hien_thi = ""
    ket_thuc_hien_thi = ""

    if da_tim:
        try:
            ma_loai_int = int(ma_loai_ban)
            dt_bat_dau = datetime.fromisoformat(gio_bat_dau)
            dt_ket_thuc = datetime.fromisoformat(gio_ket_thuc)
        except (ValueError, TypeError):
            flash("Vui lòng chọn loại bàn và nhập đầy đủ giờ bắt đầu, giờ kết thúc hợp lệ.", "danger")
        else:
            bat_dau_sql = dt_bat_dau.strftime("%Y-%m-%d %H:%M:%S")
            ket_thuc_sql = dt_ket_thuc.strftime("%Y-%m-%d %H:%M:%S")
            bat_dau_hien_thi = dt_bat_dau.strftime("%d/%m/%Y %H:%M")
            ket_thuc_hien_thi = dt_ket_thuc.strftime("%d/%m/%Y %H:%M")

            for lb in ds_loai_ban:
                if lb["MaLoaiBan"] == ma_loai_int:
                    ten_loai_chon = lb["TenLoai"]
                    break

            try:
                so_ban_trong = db.goi_ham("fn_DemBanTrong", ma_loai_int, bat_dau_sql, ket_thuc_sql)
            except db.LoiNghiepVu as e:
                flash(e.thong_bao, "danger")
            else:
                try:
                    ds_chi_tiet = db.goi_thu_tuc(
                        "sp_ChiTietBanTheoKhungGio",
                        (ma_loai_int, bat_dau_sql, ket_thuc_sql),
                    )
                except db.LoiNghiepVu:
                    ds_chi_tiet = []
    else:
        # Gợi ý giá trị mặc định trên form lần đầu mở trang
        gio_bat_dau = "2025-10-25T18:00"
        gio_ket_thuc = "2025-10-25T20:00"
        if ds_loai_ban:
            ma_loai_ban = str(ds_loai_ban[0]["MaLoaiBan"])

    return render_template(
        "ban_trong/kiem_tra.html",
        ds_loai_ban=ds_loai_ban,
        ma_loai_ban=ma_loai_ban,
        gio_bat_dau=gio_bat_dau,
        gio_ket_thuc=gio_ket_thuc,
        da_tim=da_tim,
        so_ban_trong=so_ban_trong,
        ds_chi_tiet=ds_chi_tiet,
        ten_loai_chon=ten_loai_chon,
        bat_dau_hien_thi=bat_dau_hien_thi,
        ket_thuc_hien_thi=ket_thuc_hien_thi,
        GOI_Y_DEMO=GOI_Y_DEMO,
    )
