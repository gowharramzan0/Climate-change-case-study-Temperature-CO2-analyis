# Climate Change: Temperature and CO₂ Analysis

How much has the world warmed since 1961, where has it warmed fastest, and is CO₂ per person linked to faster warming?

**Live dashboards:** [Tableau Public [https://public.tableau.com/app/profile/gowhar.naik/viz/ClimateChangeTemperatureandCOAnalysis/Dashboard1]

## Key findings
- The world is about **1.2 °C warmer than in 1961**: temperature change rose from +0.16 °C to +1.38 °C (vs the 1951–1980 average).
- Since 1992, warming has been **fastest in Eastern Europe, the Caucasus and the Middle East** (about 0.65–0.70 °C per decade in places such as Ukraine, Moldova, Azerbaijan, Armenia and Greenland).
- Higher CO₂ per person goes with faster warming, but the link is **weak to moderate** (r ≈ 0.33, 188 countries) and does not prove cause.
- The top-emitting quarter of countries warmed about **45% faster** than the lowest quarter (0.43 vs 0.29 °C per decade).

## Data
| Dataset | Source |
|---|---|
| Temperature change vs 1951–1980 baseline, 1961–2022 | [FAO (FAOSTAT)](https://www.fao.org/faostat/en/#data/ET), via [Kaggle](https://www.kaggle.com/datasets/tarunrm09/climate-change-indicators) (CC BY-NC-SA 3.0 IGO) |
| CO₂ emissions per capita | [Our World in Data](https://ourworldindata.org/) |

Raw files are not included; download them from the sources above.

## Method
1. **Process:** loaded both files into PostgreSQL, reshaped temperature from wide to long, and joined on ISO3 + year.
2. **Analyze:** yearly and decadal averages, warming trend per country (`REGR_SLOPE`), correlation (`CORR`) and emission quartiles (`NTILE`). Trends use a common **1992–2022** window so countries with shorter records compare fairly.
3. **Share:** exported results to CSV and built two dashboards in Tableau.

## Repository
```
├── README.md
├── sql/
│   ├── 01_setup.sql              # creates the tables
│   ├── 02_analysis.sql           # reshape, join, quality checks, analysis
├── Exported tables/                      # query results used in Tableau (derived tables)
└── Visualizations/                       # four viz made in Tableau
```

## Limitations
- Correlation is not causation: CO₂ mixes globally, so a country's own emissions don't explain its own warming.
- Per-capita emissions are not total emissions.
- Some countries have missing temperature or CO₂ data (excluded from calculations, not filled).
- Country averages are not area-weighted, and the data ends in 2022.

## Tools
PostgreSQL · Tableau Public
