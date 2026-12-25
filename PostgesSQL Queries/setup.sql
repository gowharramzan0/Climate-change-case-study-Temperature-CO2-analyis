-- SETUP: create the two tables (run this first)
DROP TABLE IF EXISTS temperature_raw;
CREATE TABLE temperature_raw (
  country text,
  iso3 text,
  f1961 numeric,
  f1962 numeric,
  f1963 numeric,
  f1964 numeric,
  f1965 numeric,
  f1966 numeric,
  f1967 numeric,
  f1968 numeric,
  f1969 numeric,
  f1970 numeric,
  f1971 numeric,
  f1972 numeric,
  f1973 numeric,
  f1974 numeric,
  f1975 numeric,
  f1976 numeric,
  f1977 numeric,
  f1978 numeric,
  f1979 numeric,
  f1980 numeric,
  f1981 numeric,
  f1982 numeric,
  f1983 numeric,
  f1984 numeric,
  f1985 numeric,
  f1986 numeric,
  f1987 numeric,
  f1988 numeric,
  f1989 numeric,
  f1990 numeric,
  f1991 numeric,
  f1992 numeric,
  f1993 numeric,
  f1994 numeric,
  f1995 numeric,
  f1996 numeric,
  f1997 numeric,
  f1998 numeric,
  f1999 numeric,
  f2000 numeric,
  f2001 numeric,
  f2002 numeric,
  f2003 numeric,
  f2004 numeric,
  f2005 numeric,
  f2006 numeric,
  f2007 numeric,
  f2008 numeric,
  f2009 numeric,
  f2010 numeric,
  f2011 numeric,
  f2012 numeric,
  f2013 numeric,
  f2014 numeric,
  f2015 numeric,
  f2016 numeric,
  f2017 numeric,
  f2018 numeric,
  f2019 numeric,
  f2020 numeric,
  f2021 numeric,
  f2022 numeric
);

-- STEP 1: Turn the wide temperature table into a long one
-- (Postgres has no UNPIVOT, so we use jsonb_each_text:
--  it turns each row into "column name / value" pairs)

DROP TABLE IF EXISTS co2;
CREATE TABLE co2 (
   iso3 text,
   country text,
  year int,
  co2_per_capita numeric
);

DROP TABLE IF EXISTS temp_long;
CREATE TABLE temp_long AS
SELECT
  t.country,
  t.iso3,
  SUBSTR(j.key, 2)::int AS year,        -- 'f1961' -> 1961
  NULLIF(j.value, '')::numeric AS temp_change
FROM temperature_raw AS t,
     jsonb_each_text(to_jsonb(t)) AS j(key, value)
WHERE j.key ~ '^f[0-9]{4}$';            -- keep only the year columns

-- Check: should be 225 countries x 62 years = 13950 rows
SELECT * FROM co2;

-- STEP 2: Merge with CO2 (LEFT JOIN on iso3 + year)

DROP TABLE IF EXISTS climate_merged;
CREATE TABLE climate_merged AS
SELECT t.country, t.iso3, t.year, t.temp_change,
		  c.co2_per_capita
FROM temp_long as t
LEFT JOIN co2 as c
	ON t.iso3 = c.iso3
	AND t.year = c.year;

SELECT *
FROM climate_merged

--STEP 3: Data quality checks
--Missing values in each column

SELECT 
	COUNT(*) as total_rows,
	COUNT(*) - COUNT(temp_change) as missing_temp,
	COUNT(*) - COUNT(co2_per_capita) as missing_co2_per_capita,
	
FROM climate_merged;


--One summary row per country table
DROP TABLE IF EXISTS country_summary;
CREATE TABLE country_summary AS
SELECT
  country,
  iso3,
  ROUND((REGR_SLOPE(temp_change, year) * 10)::numeric, 3) AS warming_per_decade,
  COUNT(temp_change) AS years_of_data,
  ROUND(AVG(co2_per_capita), 2) AS avg_co2_pc,
  ROUND(MAX(co2_per_capita) FILTER (WHERE year = 2022), 2) AS co2_pc_2022
FROM climate_merged
GROUP BY country, iso3
HAVING COUNT(temp_change) >= 30
ORDER BY warming_per_decade DESC;

--Create Country map Table

CREATE TABLE country_map_data AS
SELECT
  country,
  iso3,
  CASE WHEN COUNT(temp_change) FILTER (WHERE year >= 1992) >= 28
       THEN ROUND((REGR_SLOPE(temp_change, year) FILTER (WHERE year >= 1992) * 10)::numeric, 3)
  END AS warming_per_decade_1992_2022,
  COUNT(temp_change) FILTER (WHERE year >= 1992) AS years_1992_2022,
  ROUND((REGR_SLOPE(temp_change, year) * 10)::numeric, 3) AS warming_per_decade_full,
  COUNT(temp_change) AS years_full_record,
  ROUND(AVG(co2_per_capita), 2) AS avg_co2_pc,
  ROUND(MAX(co2_per_capita) FILTER (WHERE year = 2022), 2) AS co2_pc_2022,
  ROUND(AVG(co2_per_capita) FILTER (WHERE year >= 1992), 2) AS avg_co2_pc_1992_2022
FROM climate_merged
GROUP BY country, iso3
HAVING COUNT(temp_change) >= 30;




