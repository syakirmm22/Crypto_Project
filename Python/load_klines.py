"""
load_klines.py - Extract daily candles from Binance and load them into raw.klines.

Run from the project folder:   python Python/load_klines.py
Safe to re-run: candles already in the table are skipped (ON CONFLICT DO NOTHING).
"""
import os
import time
from datetime import datetime, timezone
from decimal import Decimal

import psycopg2
import requests
from dotenv import load_dotenv
from psycopg2.extras import execute_values
from sqlalchemy.util import symbol

API_URL = "https://data-api.binance.vision/api/v3/klines"
INTERVAL = "1d"
START_DATE = "2021-01-01"
LIMIT = 1000  # max candles Binance returns per request


def get_connection():
    """Connect to PostgreSQL using the values in your .env file."""
    load_dotenv()
    return psycopg2.connect(
        host=os.getenv("DB_HOST"),
        port=os.getenv("DB_PORT"),
        dbname=os.getenv("DB_NAME"),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD"),
    )


def get_symbols(conn):
    """The coin list lives in the database, not in Python - add a coin there and it gets loaded."""
    with conn.cursor() as cur:
        cur.execute("SELECT symbol FROM analytics.dim_coin ORDER BY coin_id;")
        return [row[0] for row in cur.fetchall()]


def to_ms(date_str):
    """'2021-01-01' -> Unix milliseconds (UTC), the format Binance uses."""
    dt = datetime.strptime(date_str, "%Y-%m-%d").replace(tzinfo=timezone.utc)
    return int(dt.timestamp() * 1000)


def fetch_klines(symbol, start_ms):
    """Page through the API 1000 candles at a time until we reach today."""
    all_candles = []
    now_ms = int(time.time() * 1000)

    while True:
        params = {"symbol": symbol, "interval": INTERVAL,
                  "startTime": start_ms, "limit": LIMIT}
        r = requests.get(API_URL, params=params, timeout=15)
        r.raise_for_status()
        batch = r.json()
        if not batch:
            break
        all_candles.extend(batch)
        if len(batch) < LIMIT:          # last page
            break
        start_ms = batch[-1][0] + 1     # next page starts after the last candle
        time.sleep(0.2)                 # be polite to the API

    # Drop today's candle: it's still forming, its close price isn't final yet
    return [c for c in all_candles if c[6] < now_ms]


def parse_candle(symbol, candle):
#convert the raw candle (a list of 12 items) into a TUPLE whose order matches the column list in INSERT_SQL below:
    return (symbol, INTERVAL, candle[0], Decimal(candle[1]), Decimal(candle[2]),
                  Decimal(candle[3]), Decimal(candle[4]), Decimal(candle[5]), candle[6],
                   Decimal(candle[7]), candle[8])

    raise NotImplementedError("Write parse_candle!")
     
   

INSERT_SQL = """
    INSERT INTO raw.klines
        (symbol, kline_interval, open_time_ms, open, high, low, close,
         volume, close_time_ms, quote_volume, num_trades)
    VALUES %s
    ON CONFLICT (symbol, kline_interval, open_time_ms) DO NOTHING;
"""


def main():
    conn = get_connection()
    symbols = get_symbols(conn)
    start_ms = to_ms(START_DATE)
    print(f"Loading {len(symbols)} coins from {START_DATE}...")

    for symbol in symbols:
        candles = fetch_klines(symbol, start_ms)
        rows = [parse_candle(symbol, c) for c in candles]
        if not rows:
            print(f"  {symbol:<10} no data returned")
            continue
        with conn.cursor() as cur:
            execute_values(cur, INSERT_SQL, rows, page_size=len(rows))
            inserted = cur.rowcount
        conn.commit()
        print(f"  {symbol:<10} fetched {len(rows):>5}   new rows inserted {inserted:>5}")

    conn.close()
    print("Done.")


if __name__ == "__main__":
    main()

# ---------------------------------------------------------------------
# QUICK TEST for parse_candle (paste into a Python shell, or temporarily
# swap main() above for these lines):
#
#   sample = [1796342400000, '52853.16000000', '53637.54000000',
#             '42000.00000000', '45500.00000000', '126343.74809000',
#             1796428799999, '6112345678.12000000', 4567890, '0', '0', '0']
#   print(parse_candle("BTCUSDT", sample))
#
# Expected: a tuple of 11 values, starting ('BTCUSDT', '1d', 1796342400000, Decimal('52853.16000000'), ...
# ---------------------------------------------------------------------
