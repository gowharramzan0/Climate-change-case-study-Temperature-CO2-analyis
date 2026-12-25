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


-- ANALYSIS 6: correlation between warming and CO2 per capita

SELECT
  ROUND(CORR(warming_per_decade, avg_co2_pc)::numeric, 3)  AS corr_with_avg_co2,
  ROUND(CORR(warming_per_decade, co2_pc_2022)::numeric, 3) AS corr_with_2022_co2
FROM country_summary
WHERE avg_co2_pc IS NOT NULL;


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


