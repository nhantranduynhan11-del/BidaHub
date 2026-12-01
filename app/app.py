"""Ứng dụng web BidaHub: các màn hình khách hàng (3.1, 3.2), bàn trống và doanh thu (3.3)."""
import os

from dotenv import load_dotenv
from flask import Flask, render_template, request, url_for

import db
from routes.khach_hang import bp as bp_khach_hang
from routes.ban_trong import bp as bp_ban_trong
from routes.thong_ke import bp as bp_thong_ke

load_dotenv()

app = Flask(__name__)
app.secret_key = os.getenv("SECRET_KEY", "bidahub-chi-dung-khi-phat-trien")

app.register_blueprint(bp_khach_hang)   # màn hình 3.1, 3.2
app.register_blueprint(bp_ban_trong)    # màn hình 3.3: fn_DemBanTrong
app.register_blueprint(bp_thong_ke)     # màn hình 3.3: sp_ThongKeDoanhThu

# Menu: (tên endpoint, nhãn)
MENU = [
    ("khach_hang.danh_sach", "Khách hàng"),
    ("ban_trong.kiem_tra", "Bàn trống"),
    ("thong_ke.doanh_thu", "Doanh thu"),
]


@app.context_processor
def them_menu():
    muc = [(url_for(ep), nhan, ep.split(".")[0] == request.blueprint)
           for ep, nhan in MENU if ep in app.view_functions]
    return {"menu": muc}


@app.route("/")
def trang_chu():
    """Trang chủ kiêm kiểm tra kết nối: gọi thủ tục sp_TraCuuKhachHang và báo số khách hàng."""
    try:
        so_khach = len(db.goi_thu_tuc("sp_TraCuuKhachHang"))
        loi = None
    except db.LoiNghiepVu as e:
        so_khach, loi = None, e.thong_bao
    return render_template("trang_chu.html", so_khach=so_khach, loi=loi)


@app.errorhandler(db.LoiNghiepVu)
def xu_ly_loi_nghiep_vu(e):
    """Lỗi CSDL mà route không tự bắt: hiện nguyên văn câu thông báo."""
    return render_template("loi.html", thong_bao=e.thong_bao), 400
