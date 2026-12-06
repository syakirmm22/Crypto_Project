# Crypto Market & Trading Strategy Analytics

End-to-end analytics project: Python extracts daily price data for 12 cryptocurrencies
from the Binance public API, PostgreSQL models and analyses it (star schema, window
functions, an SQL-based strategy backtest), and Power BI presents the results.

> 🚧 Work in progress — Dec 2026

## Architecture
```
Binance API  ──►  Python (extract & load)  ──►  PostgreSQL
                                                 ├─ raw schema        (data as received)
                                                 └─ analytics schema  (star schema + views)
                                                          │
                                                          ▼
                                                     Power BI dashboard
```

## Tech stack
Python (requests, pandas, SQLAlchemy) · PostgreSQL · Power BI · Git

## Repository structure
```
Python/   extraction & loading scripts
SQL/      schema, transformations, analysis queries (run in numbered order)
```

## How to run
1. Install PostgreSQL and create a database called `crypto_analytics`
2. Run the scripts in `SQL/` in numbered order
3. `pip install -r requirements.txt`
4. Copy `.env.example` to `.env` and fill in your database password
5. Run the loader in `Python/` (coming soon)

## Key findings
_Coming soon._

## Author
Syakir Safare — BSc Applied Computing (Fintech), Singapore Institute of Technology
