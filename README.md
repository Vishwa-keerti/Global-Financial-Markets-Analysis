# Global Financial Markets Analysis

**Historical market data cleaning and SQL-based financial analysis | Python (Pandas) · PostgreSQL**

## Project Overview

This project explores historical price movements across five global financial markets. I used **Python and Pandas** to clean and combine raw CSV files, then **PostgreSQL** to analyze price performance, returns, volatility, drawdowns, and relationships between markets using SQL.

**Project files:** [Python data-cleaning script](clean_data.py) · [SQL analysis queries](market_data_analysis.sql)

## 1. Data Collection and Cleaning with Pandas

**Original dataset:** [Stock Market Dataset — Hareeshkesavan (GitHub)](https://github.com/Hareeshkesavan/Stock-Market-Dataset)

I worked with historical data for:

| Market | Asset category | Records after cleaning |
|---|---|---:|
| NIFTY 50 | Indian equity index | 2,786 |
| S&P 500 | US equity index | 2,827 |
| Nikkei 225 | Japanese equity index | 2,756 |
| Gold | Gold futures price series | 2,501 |
| Brent Oil | Brent oil futures price series | 2,903 |
| **Total** | | **13,773** |

The cleaning workflow in [`clean_data.py`](clean_data.py) includes:

1. Reading the five historical CSV files with Pandas.
2. Standardizing inconsistent date formats and converting dates into a common format.
3. Cleaning price fields and converting percentage-change values into numeric form.
4. Adding a `market` identifier and combining all five datasets into one table.
5. Removing records with invalid required values and checking for duplicate `(market, date)` combinations.
6. Exporting the consolidated dataset as `market_data_clean.csv` for PostgreSQL analysis.

**Cleaning summary:** 13,773 rows; no duplicate market-date combinations detected; combined date range **2015-01-01 to 2026-03-31**. Individual markets may have different start and end dates.

## 2. PostgreSQL Database

Imported the cleaned CSV into a PostgreSQL table named `market_data`, with the following fields:

| Column | Meaning |
|---|---|
| `date` | Recorded market date |
| `market` | Market name |
| `price` | Recorded closing/settlement price field |
| `open` | Opening price |
| `high` | Highest recorded price |
| `low` | Lowest recorded price |
| `change_pct` | Percentage change provided in the source data |

The table uses a composite primary key on `(date, market)` and basic constraints for positive prices and valid high/low values.

## 3. SQL Analysis

**[View the complete SQL analysis file](market_data_analysis.sql)**

The project uses **CTEs, window functions, views, conditional aggregation, self-joins, and statistical functions**.

| Analysis | Purpose | Main SQL concepts |
|---|---|---|
| Overall price change | Compare first and last recorded prices for each market | `DISTINCT ON`, CTEs |
| Daily returns | Calculate percentage change from the previous recorded price | `LAG()`, `CREATE VIEW` |
| Annual performance | Compare first and last prices within each year | `ROW_NUMBER()`, conditional aggregation |
| Extreme daily returns | Find the dates of the largest positive and negative daily movements | `ROW_NUMBER()`, `MAX(CASE WHEN ...)` |
| Volatility | Estimate daily and annualized return variability | `STDDEV_SAMP()`, `SQRT()` |
| Rolling volatility | Track volatility over a moving 30-observation window | `ROWS BETWEEN 29 PRECEDING AND CURRENT ROW` |
| Maximum drawdown | Measure the deepest decline from a previously observed price peak | Running `MAX()`, `MIN()` |
| Market correlations | Examine linear relationships between pairs of daily-return series | Self-join on date, `CORR()` |
| Monthly performance ranking | Rank markets by first-to-last recorded price change within each month | `DATE_TRUNC()`, `ROW_NUMBER()`, `RANK()` |

### Key calculations

**Price change / period return**

```text
(Last recorded price - First recorded price) / First recorded price × 100
```

**Daily return**

```text
(Current recorded price - Previous recorded price) / Previous recorded price × 100
```

**Estimated annualized volatility**

```text
Sample standard deviation of daily returns × √252
```

**Drawdown**

```text
(Current price - Running historical peak) / Running historical peak × 100
```

**Correlation:** Pearson correlation of daily returns, using dates available in both compared markets.

## 4. Key Findings

### Overall price change

Gold recorded the largest first-to-last price increase in the initial comparison, approximately **194.42%** over its available sample period. Brent Oil recorded the smallest increase, approximately **9.77%**.

| Market | First-to-last price change |
|---|---:|
| Gold | +194.42% |
| S&P 500 | +117.20% |
| Nikkei 225 | +93.32% |
| NIFTY 50 | +69.57% |
| Brent Oil | +9.77% |

These are price changes over each market's available sample period, not annualized investment returns.

### Annualized volatility

Volatility was estimated as the sample standard deviation of recorded daily returns multiplied by √252.

| Market | Daily volatility | Annualized volatility |
|---|---:|---:|
| Brent Oil | 2.4888% | **39.5079%** |
| Nikkei 225 | 1.3420% | **21.3037%** |
| S&P 500 | 1.1239% | **17.8416%** |
| Gold | 1.0881% | **17.2730%** |
| NIFTY 50 | 1.0242% | **16.2592%** |

Brent Oil had the highest estimated volatility, while NIFTY 50 had the lowest.

### Maximum drawdown

Maximum drawdown measures the largest decline from a running historical price peak to a subsequent recorded price.

| Market | Maximum drawdown |
|---|---:|
| Brent Oil | **−77.60%** |
| NIFTY 50 | **−38.44%** |
| S&P 500 | **−33.93%** |
| Nikkei 225 | **−31.80%** |
| Gold | **−20.98%** |

Brent Oil had the deepest peak-to-trough decline in this analysis. Gold had the smallest maximum drawdown among the five series.

### Gold and NIFTY 50 correlation

The Pearson correlation between matched daily returns of Gold and NIFTY 50 was approximately **0.0121**. This is close to zero and indicates almost no linear relationship between these two return series over the matched observations in this dataset.

This result applies only to the Gold–NIFTY 50 pair; it should not be generalized to every pair of markets.

### Interpretation

The results show why price appreciation, volatility, drawdown, and correlation should be considered separately. A market can have a large historical price increase while also experiencing substantial volatility or drawdowns. These descriptive statistics explain the behavior observed in this dataset; they do not predict future performance.

Markets have different available observation counts and potentially different sample boundaries. Returns based on these price series do not necessarily represent investable total returns. The conventional √252 annualization is an approximation, particularly because the datasets cover different trading calendars and may contain gaps between recorded observations.

## 5. Repository Files

```text
Global-Financial-Markets-Analysis/
├── README.md
├── clean_data.py
└── market_data_analysis.sql
```

- [`clean_data.py`](clean_data.py) — Pandas data-cleaning and consolidation workflow.
- [`market_data_analysis.sql`](market_data_analysis.sql) — SQL queries for the market analyses described above.
- [Original raw dataset repository](https://github.com/Hareeshkesavan/Stock-Market-Dataset) — source of the historical CSV files.

**Note:** Download the original CSVs from the linked source and place them in the `data/` folder expected by `clean_data.py` before running the script. The cleaned CSV is generated locally and is not currently included in this repository.

## 6. Skills Demonstrated

**Python:** Pandas, CSV processing, data validation, data transformation  
**SQL/PostgreSQL:** Database constraints, CTEs, views, window functions, conditional aggregation, ranking, self-joins, statistical analysis  
**Financial analysis:** Returns, volatility, drawdown, market correlation, comparative performance

---

*For educational and portfolio purposes only. This analysis is not investment advice.*
## Author

**Vishwa Keerti**

- GitHub: [My GitHub Profile](https://github.com/Vishwa-keerti)
