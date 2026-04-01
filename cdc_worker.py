import time
from datetime import datetime

import mysql.connector
from pymongo import MongoClient

# --- MySQL bağlantı ayarları ---
mysql_config = {
    "host": "localhost",
    "user": "root",           # KENDI MySQL kullanici adini yaz
    "password": "yasamak1111",  # KENDI MySQL sifreni yaz
    "database": "cdc_demo"
}

# --- MongoDB bağlantı ayarları ---
# Local MongoDB icin genelde bu yeterli:
mongo_client = MongoClient("mongodb://localhost:27017/")

mongo_db = mongo_client["cdc_demo"]
mongo_collection = mongo_db["cdc_logs"]  # log koleksiyonu


def get_mysql_connection():
    """MySQL'e baglan ve connection dondur."""
    return mysql.connector.connect(**mysql_config)


def fetch_unprocessed_logs(conn):
    """processed = 0 olan loglari getir."""
    query = """
        SELECT log_id, operation, table_name, order_id, customer_id,
               product, amount, status, changed_at
        FROM Orders_log
        WHERE processed = 0
        ORDER BY log_id ASC
    """
    cursor = conn.cursor(dictionary=True)
    cursor.execute(query)
    rows = cursor.fetchall()
    cursor.close()
    return rows


def mark_logs_as_processed(conn, log_ids):
    """Verilen log_id'leri processed = 1 yap."""
    if not log_ids:
        return

    query = "UPDATE Orders_log SET processed = 1 WHERE log_id IN ({})".format(
        ",".join(["%s"] * len(log_ids))
    )

    cursor = conn.cursor()
    cursor.execute(query, log_ids)
    conn.commit()
    cursor.close()


def log_to_mongo(log_row):
    """Bir log satirini MongoDB'ye yaz."""
    doc = {
        "operation": log_row["operation"],
        "table": log_row["table_name"],
        "order_id": log_row["order_id"],
        "customer_id": log_row["customer_id"],
        "product": log_row["product"],
        "amount": float(log_row["amount"]) if log_row["amount"] is not None else None,
        "status": log_row["status"],
        "changed_at": log_row["changed_at"],
        "synced_at": datetime.utcnow()
    }
    mongo_collection.insert_one(doc)


def main_loop(poll_interval=5):
    """Belirli araliklarla Orders_log tablosunu kontrol eden dongu."""
    print("CDC worker basladi. Her", poll_interval,
          "saniyede bir Orders_log tablosunu kontrol edecek.")

    while True:
        try:
            conn = get_mysql_connection()
            logs = fetch_unprocessed_logs(conn)

            if logs:
                print(f"{len(logs)} adet yeni log bulundu.")
            else:
                print("Yeni log yok.")

            processed_ids = []

            for row in logs:
                print("Mongo'ya yaziliyor:", row)
                log_to_mongo(row)
                processed_ids.append(row["log_id"])

            if processed_ids:
                mark_logs_as_processed(conn, processed_ids)
                print(f"{len(processed_ids)} log islenip processed = 1 yapildi.")

            conn.close()

        except Exception as e:
            print("Hata olustu:", e)

        # Bir sonraki kontrol oncesi bekle
        time.sleep(poll_interval)


if __name__ == "__main__":
    main_loop(poll_interval=5)
