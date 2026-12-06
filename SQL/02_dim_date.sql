INSERT INTO analytics.dim_date
    (date_key, year, quarter, month, month_name, week_of_year, day_of_week, day_name, is_weekend)
SELECT
    d::date,
    EXTRACT(YEAR FROM d)::smallint,
    EXTRACT(QUARTER FROM d)::smallint,   -- quarter
    EXTRACT(MONTH FROM d)::smallint,   -- month number
    TO_CHAR(d, 'FMMonth'),   -- month name, e.g. 'December'
    EXTRACT(WEEK FROM d)::smallint,   -- week of year
    EXTRACT(ISODOW FROM d)::smallint,   -- 1 = Mon ... 7 = Sun
    TO_CHAR(d, 'FMDay'),   -- day name, e.g. 'Sunday'
    EXTRACT(ISODOW FROM d) IN (6, 7)    -- TRUE if Sat or Sun (hint: use the day_of_week logic)
FROM generate_series('2020-01-01'::date, '2027-12-31'::date, interval '1 day') AS d
ON CONFLICT (date_key) DO NOTHING; 
