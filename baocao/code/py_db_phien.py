@contextmanager
def _phien():
    try:
        conn = pyodbc.connect(_chuoi_ket_noi())
    except pyodbc.Error as e:
        raise bat_loi(e) from e
    try:
        yield conn
    finally:
        conn.close()
