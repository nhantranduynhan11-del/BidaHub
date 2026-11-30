def _chuoi_ket_noi():
    return (
        f"DRIVER={{{os.getenv('DB_DRIVER', 'ODBC Driver 18 for SQL Server')}}};"
        f"SERVER={os.getenv('DB_SERVER', 'localhost')};"
        f"DATABASE={os.getenv('DB_NAME', 'BidaHub')};"
        "Trusted_Connection=yes;TrustServerCertificate=yes;"
    )
