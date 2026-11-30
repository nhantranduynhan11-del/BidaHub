def _kiem_tra_form(form):
    """Kiểm tra dữ liệu nhập trên form trước khi gọi thủ tục CSDL."""
    ho = form.get("ho", "").strip()
    ten_dem = form.get("ten_dem", "").strip()
    ten = form.get("ten", "").strip()
    ngay_sinh_str = form.get("ngay_sinh", "").strip()
    gioi_tinh = form.get("gioi_tinh", "").strip()
    so_dien_thoai = form.get("so_dien_thoai", "").strip()

    loi = []
    if not ho:
        loi.append("Vui lòng nhập họ của khách hàng.")
    elif len(ho) > 30:
        loi.append("Họ của khách hàng không được vượt quá 30 ký tự.")

    if len(ten_dem) > 30:
        loi.append("Tên đệm không được vượt quá 30 ký tự.")

    if not ten:
        loi.append("Vui lòng nhập tên của khách hàng.")
    elif len(ten) > 30:
        loi.append("Tên của khách hàng không được vượt quá 30 ký tự.")

    if gioi_tinh and gioi_tinh not in GIOI_TINH:
        loi.append("Giới tính không hợp lệ (chỉ chọn Nam, Nữ hoặc Khác).")

    ngay_sinh = None
    if ngay_sinh_str:
        try:
            ngay_sinh = date.fromisoformat(ngay_sinh_str)
            hom_nay = date.today()
            if ngay_sinh > hom_nay:
                loi.append("Ngày sinh không được lớn hơn ngày hiện tại.")
            elif hom_nay.year - ngay_sinh.year > 120:
                loi.append("Tuổi khách hàng không hợp lệ (vượt quá 120 tuổi).")
        except ValueError:
            loi.append("Ngày sinh không đúng định dạng YYYY-MM-DD.")

    if so_dien_thoai and not _MAU_SDT.match(so_dien_thoai):
        loi.append("Số điện thoại phải gồm đúng 10 chữ số và bắt đầu bằng số 0.")

    du_lieu = {
        "ho": ho,
        "ten_dem": ten_dem or None,
        "ten": ten,
        "ngay_sinh": ngay_sinh_str or None,
        "gioi_tinh": gioi_tinh or None,
        "so_dien_thoai": so_dien_thoai or None,
    }
    return du_lieu, loi
