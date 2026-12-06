-- =====================================================================
-- 01_create_schema.sql
-- Crypto Market & Trading Strategy Analytics
-- Run this in pgAdmin (Query Tool) while connected to crypto_analytics
-- =====================================================================

-- Two layers:
--   raw       -> data exactly as the API returns it (never edited)
--   analytics -> clean, modelled star schema that Power BI reads
CREATE SCHEMA IF NOT EXISTS raw;
CREATE SCHEMA IF NOT EXISTS analytics;


-- ---------------------------------------------------------------------
-- RAW LAYER
-- One row per candle ("kline") from Binance.
-- Primary key stops duplicates if you re-run the Python loader.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS raw.klines (
    symbol          TEXT          NOT NULL,      -- e.g. BTCUSDT
    kline_interval  TEXT          NOT NULL,      -- e.g. 1d
    open_time_ms    BIGINT        NOT NULL,      -- Unix time in milliseconds
    open            NUMERIC(28,10),
    high            NUMERIC(28,10),
    low             NUMERIC(28,10),
    close           NUMERIC(28,10),
    volume          NUMERIC(38,10),              -- in base asset (e.g. BTC)
    close_time_ms   BIGINT,
    quote_volume    NUMERIC(38,10),              -- in quote asset (USDT)
    num_trades      INTEGER,
    loaded_at       TIMESTAMPTZ   NOT NULL DEFAULT now(),
    PRIMARY KEY (symbol, kline_interval, open_time_ms)
);


-- ---------------------------------------------------------------------
-- ANALYTICS LAYER (star schema)
--   dim_coin          -> one row per coin
--   dim_date          -> one row per calendar day
--   fact_price_daily  -> one row per coin per day
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS analytics.dim_coin (
    coin_id      SERIAL PRIMARY KEY,
    symbol       TEXT UNIQUE NOT NULL,   -- BTCUSDT
    base_asset   TEXT NOT NULL,          -- BTC
    quote_asset  TEXT NOT NULL,          -- USDT
    coin_name    TEXT,
    category     TEXT                    -- Layer 1, DeFi, Meme, ...
);

CREATE TABLE IF NOT EXISTS analytics.dim_date (
    date_key      DATE PRIMARY KEY,
    year          SMALLINT,
    quarter       SMALLINT,
    month         SMALLINT,
    month_name    TEXT,
    week_of_year  SMALLINT,
    day_of_week   SMALLINT,   -- 1 = Monday ... 7 = Sunday
    day_name      TEXT,
    is_weekend    BOOLEAN
);

CREATE TABLE IF NOT EXISTS analytics.fact_price_daily (
    coin_id       INT  NOT NULL REFERENCES analytics.dim_coin(coin_id),
    date_key      DATE NOT NULL REFERENCES analytics.dim_date(date_key),
    open          NUMERIC(28,10),
    high          NUMERIC(28,10),
    low           NUMERIC(28,10),
    close         NUMERIC(28,10),
    volume        NUMERIC(38,10),
    quote_volume  NUMERIC(38,10),
    num_trades    INTEGER,
    PRIMARY KEY (coin_id, date_key)
);


-- ---------------------------------------------------------------------
-- Seed the coin list (edit freely: add coins you actually trade)
-- ---------------------------------------------------------------------
INSERT INTO analytics.dim_coin (symbol, base_asset, quote_asset, coin_name, category) VALUES
    ('BTCUSDT',  'BTC',  'USDT', 'Bitcoin',   'Store of Value'),
    ('ETHUSDT',  'ETH',  'USDT', 'Ethereum',  'Layer 1'),
    ('SOLUSDT',  'SOL',  'USDT', 'Solana',    'Layer 1'),
    ('BNBUSDT',  'BNB',  'USDT', 'BNB',       'Exchange'),
    ('XRPUSDT',  'XRP',  'USDT', 'XRP',       'Payments'),
    ('ADAUSDT',  'ADA',  'USDT', 'Cardano',   'Layer 1'),
    ('AVAXUSDT', 'AVAX', 'USDT', 'Avalanche', 'Layer 1'),
    ('DOTUSDT',  'DOT',  'USDT', 'Polkadot',  'Layer 0'),
    ('LINKUSDT', 'LINK', 'USDT', 'Chainlink', 'Oracle'),
    ('UNIUSDT',  'UNI',  'USDT', 'Uniswap',   'DeFi'),
    ('AAVEUSDT', 'AAVE', 'USDT', 'Aave',      'DeFi'),
    ('DOGEUSDT', 'DOGE', 'USDT', 'Dogecoin',  'Meme')
ON CONFLICT (symbol) DO NOTHING;


-- =====================================================================
-- YOUR EXERCISE: populate analytics.dim_date
-- Fill it with every day from 2020-01-01 to 2027-12-31 in ONE query.
--
-- Hints:
--   * generate_series('2020-01-01'::date, '2027-12-31'::date, interval '1 day')
--     produces one row per day
--   * EXTRACT(YEAR FROM d), EXTRACT(QUARTER ...), EXTRACT(WEEK ...),
--     EXTRACT(ISODOW ...)  (ISODOW gives 1 = Monday ... 7 = Sunday)
--   * EXTRACT returns a numeric, so cast with ::smallint
--   * TO_CHAR(d, 'FMMonth') and TO_CHAR(d, 'FMDay') give clean names
--   * Add ON CONFLICT (date_key) DO NOTHING so it's safe to re-run
--
-- Check your work:
--   SELECT COUNT(*) FROM analytics.dim_date;          -- expect 2922
--   SELECT * FROM analytics.dim_date WHERE date_key = '2026-12-25';
-- =====================================================================
