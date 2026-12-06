"""
test_api.py - check that your machine can reach Binance's public market data.
No API key or account needed.

Run:  python python/test_api.py
"""
import requests

URLS = [
    "https://api.binance.com/api/v3/klines",
    "https://data-api.binance.vision/api/v3/klines",  # public market-data-only mirror
]
PARAMS = {"symbol": "BTCUSDT", "interval": "1d", "limit": 3}

for url in URLS:
    try:
        r = requests.get(url, params=PARAMS, timeout=10)
        print(f"{url} -> HTTP {r.status_code}")
        if r.ok:
            first = r.json()[0]
            print("  sample candle:", first[:6], "\n")
        else:
            print("  body:", r.text[:200], "\n")
    except requests.RequestException as e:
        print(f"{url} -> FAILED: {e}\n")
