def goi_ham(ten, *tham_so):
    """Chạy SELECT dbo.<ten>(...) và trả giá trị. Mã âm của hàm đổi thành LoiNghiepVu qua ma_loi.MA_AM."""
    _kiem_tra_ten(ten)
    dau_hoi = ", ".join("?" for _ in tham_so)
    with _phien() as conn:
        try:
            gia_tri = conn.cursor().execute(f"SELECT dbo.{ten}({dau_hoi})", tham_so).fetchval()
        except pyodbc.Error as e:
            raise bat_loi(e) from e
    if isinstance(gia_tri, int) and gia_tri < 0:
        raise LoiNghiepVu(ma_loi.dich_ma_am(ten, gia_tri))
    return gia_tri
