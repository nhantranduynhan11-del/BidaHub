@app.errorhandler(db.LoiNghiepVu)
def xu_ly_loi_nghiep_vu(e):
    """Lỗi CSDL mà route không tự bắt: hiện nguyên văn câu thông báo."""
    return render_template("loi.html", thong_bao=e.thong_bao), 400
