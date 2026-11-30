def goi_thu_tuc(ten, tham_so=(), ghi=False):
    """Chạy EXEC dbo.<ten> với tham số theo thứ tự; trả list[dict] của bảng kết quả đầu tiên.
    ghi=True cho thủ tục thêm/sửa/xóa: commit khi chạy xong, rollback khi lỗi."""
    _kiem_tra_ten(ten)
    tham_so = tuple(tham_so)
    dau_hoi = ", ".join("?" for _ in tham_so)
    cau_lenh = f"SET NOCOUNT ON; EXEC dbo.{ten} {dau_hoi}".rstrip()
    with _phien() as conn:
        try:
            cur = conn.cursor()
            cur.execute(cau_lenh, tham_so)
            ket_qua = None
            while True:
                if cur.description and ket_qua is None:
                    cot = [c[0] for c in cur.description]
                    ket_qua = [dict(zip(cot, dong)) for dong in cur.fetchall()]
                if not cur.nextset():   # duyệt hết để lỗi THROW ở cuối thủ tục không bị bỏ sót
                    break
            if ghi:
                conn.commit()
            return ket_qua or []
        except pyodbc.Error as e:
            conn.rollback()
            raise bat_loi(e) from e
