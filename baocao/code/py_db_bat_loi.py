def bat_loi(loi):
    """pyodbc.Error -> LoiNghiepVu.
    THROW của nhóm (mã từ 50000) giữ nguyên văn; lỗi hệ thống đổi qua ma_loi; bỏ tiền tố của driver."""
    chuoi = " ".join(str(a) for a in loi.args)
    for m in _BAN_GHI_LOI.finditer(chuoi):
        thong_diep, ma = m.group(1).strip(), int(m.group(2))
        if ma in _LOI_PHU:
            continue
        if ma >= 50000:
            return LoiNghiepVu(thong_diep)
        return LoiNghiepVu(ma_loi.dich_he_thong(ma, thong_diep))
    return LoiNghiepVu(ma_loi.dich_ket_noi(chuoi))
