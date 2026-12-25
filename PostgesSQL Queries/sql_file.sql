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


--Countries with the most missing temperature years

SELECT country, count(*) - count(temp_change) AS missing_temp
FROM climate_merged
GROUP BY country
ORDER BY missing_temp DESC;


-- Analysis 1: Global average temperature change per year.

SELECT year, ROUND(AVG(temp_change), 2) AS avg_temp_change
FROM climate_merged
GROUP BY year
ORDER BY year ;

--Analysis 2: Average by decade

SELECT (year / 10)*10 AS decade,
	ROUND(AVG(temp_change), 2) AS avg_temp_change
FROM climate_merged
GROUP BY decade
ORDER BY decade;


--Analysis 3: Countries that warmed the most
-- (average of 2013-2022 minus average of 1961-1970)

SELECT
  country,
  ROUND(AVG(temp_change) FILTER (WHERE year >= 2013), 2) AS recent_avg,
  ROUND(AVG(temp_change) FILTER (WHERE year <= 1970), 2) AS early_avg,
  ROUND(AVG(temp_change) FILTER (WHERE year >= 2013)
      - AVG(temp_change) FILTER (WHERE year <= 1970), 2) AS increase
FROM climate_merged
GROUP BY country
HAVING COUNT(temp_change) FILTER (WHERE year >= 2013) >= 8
   AND COUNT(temp_change) FILTER (WHERE year <= 1970) >= 8
ORDER BY increase DESC
LIMIT 10;



-- ANALYSIS 4: one summary row per country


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

SELECT *
FROM country_summary;


--Analysis 5: country_map_data for mapping countries with co2 and warming per decade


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



-- ANALYSIS 6: correlation between warming and CO2 per capita

SELECT
  ROUND(CORR(warming_per_decade, avg_co2_pc)::numeric, 3)  AS corr_with_avg_co2,
  ROUND(CORR(warming_per_decade, co2_pc_2022)::numeric, 3) AS corr_with_2022_co2
FROM country_summary
WHERE avg_co2_pc IS NOT NULL;



-- ANALYSIS 7: four equal emission groups by average CO2 per capita (1992-2022)

SELECT
  CASE emission_group
    WHEN 1 THEN 'Q1: Lowest Emitters'  WHEN 2 THEN 'Q2: Low-Mid Emitters'
    WHEN 3 THEN 'Q3: High-Mid Emitters' WHEN 4 THEN 'Q4: Top Emitters'
  END AS "group",
  COUNT(*) AS countries,
  MIN(avg_co2_pc_1992_2022) AS min_co2,
  MAX(avg_co2_pc_1992_2022) AS max_co2,
  ROUND(AVG(warming_per_decade_1992_2022), 3) AS avg_warming_per_decade
FROM (
  SELECT *, NTILE(4) OVER (ORDER BY avg_co2_pc_1992_2022, country) AS emission_group
  FROM country_map_data
  WHERE warming_per_decade_1992_2022 IS NOT NULL
    AND avg_co2_pc_1992_2022 IS NOT NULL
) AS grouped
GROUP BY emission_group
ORDER BY emission_group;


--Analysis 8: Top 10 countries by co2 per capita in 2022 with 1992-2022 warming

SELECT
  REPLACE(REPLACE(country, ', Kingdom of', ''), ' Darussalam', '') AS country,
  co2_pc_2022,
  warming_per_decade_1992_2022
FROM country_map_data
WHERE co2_pc_2022 IS NOT NULL
ORDER BY co2_pc_2022 DESC
LIMIT 10;



--max temp and co2 emission in 1961 and 2022 for each country
--temp and co2 increase for each country

SELECT 
	country,
	iso3,
	MAX(temp_change) FILTER(WHERE year = 1961) AS temp_1961,
	MAX(temp_change) FILTER(WHERE year = 2022) AS temp_2022,
	MAX(co2_per_capita) FILTER(WHERE year = 1961) AS co2_1961,
	MAX(co2_per_capita) FILTER(WHERE year = 2022) AS co2_2022,

	MAX(temp_change) FILTER(WHERE year = 2022) 
	- MAX(temp_change) FILTER(WHERE year = 1961) AS temp_increaes,
	MAX(co2_per_capita) FILTER(WHERE year = 2022)
	- MAX(co2_per_capita) FILTER(WHERE year = 1961) AS co2_increase
FROM climate_merged
GROUP BY country, iso3
HAVING MAX(temp_change) FILTER (WHERE year = 1961) IS NOT NULL
   AND MAX(temp_change) FILTER (WHERE year = 2022) IS NOT NULL
   AND MAX(co2_per_capita) FILTER (WHERE year = 1961) IS NOT NULL
   AND MAX(co2_per_capita) FILTER (WHERE year = 2022) IS NOT NULL
ORDER BY country;


                                        --OR
SELECT *
FROM (
  SELECT
    country,
    iso3,
    MAX(temp_change)    FILTER (WHERE year = 1961) AS temp_1961,
    MAX(temp_change)    FILTER (WHERE year = 2022) AS temp_2022,
    MAX(co2_per_capita) FILTER (WHERE year = 1961) AS co2_pc_1961,
    MAX(co2_per_capita) FILTER (WHERE year = 2022) AS co2_pc_2022,
	MAX(temp_change) FILTER(WHERE year = 2022) 
	- MAX(temp_change) FILTER(WHERE year = 1961) AS temp_increase,
	MAX(co2_per_capita) FILTER(WHERE year = 2022)
	- MAX(co2_per_capita) FILTER(WHERE year = 1961) AS co2_increase
  FROM climate_merged
  GROUP BY country, iso3
) AS yearly
WHERE temp_1961 IS NOT NULL
  AND temp_2022 IS NOT NULL
  AND co2_pc_1961 IS NOT NULL
  AND co2_pc_2022 IS NOT NULL
  AND temp_increase IS NOT NULL
  AND co2_increase IS NOT NULL
ORDER BY country;


