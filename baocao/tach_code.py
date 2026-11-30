"""Tách code từ ../sql và ../app thành từng file nhỏ trong code/ để báo cáo chèn bằng \\code{...}, \\codepy{...}.

Chạy lại mỗi khi SQL hoặc code ứng dụng thay đổi (đứng trong thư mục baocao):
    python tach_code.py
Báo cáo không chép tay code nên luôn khớp với code thật trong repo.
"""
import ast
import os
import re

GOC = os.path.dirname(os.path.abspath(__file__))
SQL = os.path.join(GOC, "..", "sql")
APP = os.path.join(GOC, "..", "app")
RA = os.path.join(GOC, "code")

# Nhóm theo người viết: 1 Nhân, 2 Phong, 3 Thành, 4 Dũng, 5 Khang
NHOM_THEO_TEN = {"Trần Duy Nhân": 1, "Đào Huy Phong": 2, "Hoàng Phạm Tiến Thành": 3,
                 "Nguyễn Tiến Dũng": 4, "Phạm Phúc Khang": 5}
BANNER = re.compile(r"(?m)^-- #{20,}\n((?:--.*\n)+?)-- #{20,}\n")


def doc(ten):
    with open(os.path.join(SQL, ten), encoding="utf-8-sig") as f:
        return f.read().replace("\r\n", "\n")


def ghi(ten, noi_dung):
    with open(os.path.join(RA, ten), "w", encoding="utf-8", newline="\n") as f:
        f.write(noi_dung.strip("\n") + "\n")


def tach_theo_banner(s, dung_o=None):
    """Trả [(dòng tiêu đề banner, nội dung tới banner kế tiếp)]."""
    ds = list(BANNER.finditer(s))
    kq = []
    for i, m in enumerate(ds):
        cuoi = ds[i + 1].start() if i + 1 < len(ds) else len(s)
        kq.append((m.group(1), s[m.end():cuoi]))
    if dung_o:
        kq = [(t, n) for t, n in kq if dung_o not in t]
    return kq


def theo_nguoi(s, tien_to):
    for tieu_de, noi_dung in tach_theo_banner(s):
        for ten, so in NHOM_THEO_TEN.items():
            if ten in tieu_de.splitlines()[0]:
                ghi(f"{tien_to}_nhom{so}.sql", noi_dung)


def lo_doi_tuong(s):
    """Mỗi CREATE OR ALTER ... tới hết lô (dòng GO) thành một mục {tên: code}."""
    kq = {}
    for lo in re.split(r"(?m)^\s*GO\s*$\n?", s):
        m = re.search(r"(?m)^CREATE OR ALTER (?:PROCEDURE|FUNCTION|TRIGGER|VIEW) dbo\.(\w+)", lo)
        if m:
            kq[m.group(1)] = lo[m.start():].rstrip() + "\nGO"
    return kq


def main():
    os.makedirs(RA, exist_ok=True)
    for f in os.listdir(RA):
        os.remove(os.path.join(RA, f))

    # Mục 1.1, 1.2: bảng, dữ liệu, trigger theo nhóm của từng người
    theo_nguoi(doc("01_bang.sql"), "bang")
    du_lieu = doc("02_du_lieu.sql")
    du_lieu = du_lieu[:du_lieu.index("-- KIỂM TRA SAU KHI NẠP")]
    theo_nguoi(du_lieu, "du_lieu")
    trigger = doc("03_trigger.sql")
    theo_nguoi(trigger, "trigger")

    # Từng trigger, view, thủ tục, hàm
    doi_tuong = {}
    for ten in ("03_trigger.sql", "04_thu_tuc.sql", "05_ham.sql"):
        doi_tuong.update(lo_doi_tuong(doc(ten)))
    for ten, code in doi_tuong.items():
        ghi(ten + ".sql", code)

    # Mục 2.2: trigger 1 (nhóm RB1, kèm view dùng chung) và trigger 2 (thuộc tính dẫn xuất)
    ghi("trigger1.sql", "\n\n".join(doi_tuong[t] for t in (
        "v_VaiTroSaiChu", "trg_DUOC_CAP_RB1_KiemTraVaiTro", "trg_NHAN_VIEN_RB1_TaiKhoan",
        "trg_HOI_VIEN_RB1_TaiKhoan", "trg_VAI_TRO_RB1_KhongDoiTen")))
    ghi("trigger2.sql", "\n\n".join(doi_tuong[t] for t in (
        "trg_CHI_TIET_NHAP_RB11_TinhTongTien", "trg_PHIEU_NHAP_RB11_KhoaTongTien")))

    # Các ca trong 99_demo.sql: mỗi ca "-- 2.xy ..." thành demo_2_xy.sql
    demo = doc("99_demo.sql")
    m = re.search(r"(?ms)^(CREATE OR ALTER PROCEDURE #Loi.*?^GO\n.*?^GO\n)", demo)
    ghi("demo_tro_giup.sql", m.group(1))
    ca = list(re.finditer(r"(?m)^-- (2\.\d[a-z]) ", demo))
    for i, mc in enumerate(ca):
        cuoi = ca[i + 1].start() if i + 1 < len(ca) else len(demo)
        doan = demo[mc.start():cuoi]
        doan = re.split(r"(?m)^(?:-- #{20,}|PRINT N'';)", doan)[0]
        ghi("demo_" + mc.group(1).replace(".", "_") + ".sql", doan)

    # Code Python của ứng dụng: mỗi hàm thành py_<file>_<hàm>.py
    for file_py in ("db.py", "app.py", "routes/khach_hang.py", "routes/ban_trong.py",
                    "routes/thong_ke.py", "routes/nhan_vien.py"):
        p = os.path.join(APP, file_py)
        with open(p, encoding="utf-8") as f:
            nguon = f.read().replace("\r\n", "\n")
        dong = nguon.split("\n")
        ten_file = os.path.splitext(os.path.basename(file_py))[0]
        for nut in ast.parse(nguon).body:
            if isinstance(nut, ast.FunctionDef):
                dau = min([d.lineno for d in nut.decorator_list] + [nut.lineno])
                ghi(f"py_{ten_file}_{nut.name.lstrip('_')}.py", "\n".join(dong[dau - 1:nut.end_lineno]))
    with open(os.path.join(GOC, "..", ".env.example"), encoding="utf-8") as f:
        ghi("env_example.txt", f.read())

    print("Đã tách", len(os.listdir(RA)), "file vào", RA)


if __name__ == "__main__":
    main()
