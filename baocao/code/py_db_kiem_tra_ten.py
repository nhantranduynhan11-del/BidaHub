def _kiem_tra_ten(ten):
    if not _TEN_HOP_LE.match(ten):
        raise ValueError(f"Tên thủ tục hoặc hàm không hợp lệ: {ten!r}")
