# E-commerce Product Analytics: where shoppers drop off, and do they return?

[![Live demo](https://img.shields.io/badge/Live%20demo-Streamlit-FF4B4B?style=flat&logo=streamlit&logoColor=white)](https://cosmetics-funnel-antilles.streamlit.app/)
![PostgreSQL](https://img.shields.io/badge/-PostgreSQL%2016-4169E1?style=flat&logo=postgresql&logoColor=white)
![SQL](https://img.shields.io/badge/-SQL-4479A1?style=flat&logo=postgresql&logoColor=white)
![Docker](https://img.shields.io/badge/-Docker-2496ED?style=flat&logo=docker&logoColor=white)
![Python](https://img.shields.io/badge/-Python%203.13-3776AB?style=flat&logo=python&logoColor=white)
![Plotly](https://img.shields.io/badge/-Plotly-3F4F75?style=flat&logo=plotly&logoColor=white)

**Live dashboard:** [cosmetics-funnel-antilles.streamlit.app](https://cosmetics-funnel-antilles.streamlit.app/)

![Conversion tab of the dashboard](visualizations/dashboard_conversion.png)

---

## Problem

An online cosmetics shop in the French Antilles does not know where visitors drop off, or whether buyers come back after a first order.

*The client is fictional. The data comes from a real cosmetics e-shop outside the Antilles (see [Data](#data)).*

## Solution

A SQL diagnosis of **20.7 million real events** (views, cart additions, cart removals, purchases) over five months:

- six business questions answered in PostgreSQL, one query file per question;
- a partial index and nine materialized views for fast reads;
- a Streamlit dashboard deployed online;
- a [business recommendations memo](reports/business_recommendations.md) with a test plan and a 30/60/90-day roadmap.
- a [project charter and closing](reports/project_charter_fr.pdf) and a [client presentation](reports/client_presentation_fr.pdf), both in French.

## Impact

| Finding | Figure |
| --- | --- |
| Visitors who never add a product to cart | **75%** (1,597,754 visitors, 24.9% add to cart) |
| Weakest top categories, view → cart | **14% to 18%**, against 73% for the best one |
| Abandoned carts with a removal, vs purchased carts | **57.8% vs 15.1%**, almost 4x more frequent |
| Buyers who place a second order | **21.1%**, median 22.1 days after the first |
| Customers lost 60 days after a first order in November | **80.4%**, the promo cohort retains less than October (73.3%) |
| Dormant buyers who still visit the shop | **7,864** customers to reactivate |
| Dashboard query time, before vs after materialized views | **28.9 s → 11 ms** |

The memo turns these findings into **6 testable recommendations**, from product page redesign to a post-purchase sequence at D+7 and D+21.

---

## Quick Start

View the dashboard locally, from the aggregated CSV files included in the repo:

```bash
git clone https://github.com/meganemmladjyn-cmyk/ecommerce-product-analytics-antilles.git && cd ecommerce-product-analytics-antilles
pip install -r requirements.txt
streamlit run app.py
```

<details>
<summary><b>Rebuild the full database from the raw data</b></summary>

1. Download the dataset from Kaggle and place the five monthly CSV files in `data/raw/`.
2. Create the environment file: `cp .env.example .env`, then set a password.
3. Start PostgreSQL: `docker compose up -d`.
4. Run the SQL files in order:

```bash
docker compose exec -T db psql -U analyst -d ecommerce < sql/01_schema.sql
docker compose exec -T db psql -U analyst -d ecommerce < sql/02_load.sql
docker compose exec -T db psql -U analyst -d ecommerce < sql/03_indexes_views.sql
```

5. Check the load: `docker compose exec -T db psql -U analyst -d ecommerce < tests/01_row_counts.sql` (expected: 20,692,840 rows).

</details>

---

## Business questions and SQL

| # | Question | File | Main SQL techniques |
| --- | --- | --- | --- |
| Q1 | Where does the funnel lose visitors, by category and brand? | `src/01_funnel.sql` | CTE, `COUNT(DISTINCT) FILTER`, `DENSE_RANK()` |
| Q2 | How much do cart removals weigh in abandonment? | `src/02_cart_removals.sql` | multi-level CTE, conditional aggregation |
| Q4 | How long and how many sessions before a first purchase? | `src/03_time_to_purchase.sql` | `JOIN`, `HAVING`, `PERCENTILE_CONT` |
| Q3 | How many buyers come back, and when? | `src/04_repurchase.sql` | `ROW_NUMBER()`, `LEAD()`, `PARTITION BY` |
| Q5 | What share of customers is lost after 60 days? | `src/05_churn.sql` | `INTERVAL`, `DATE_TRUNC`, cohorts |
| Q6 | Which customers are dormant but reactivable? | `src/06_dormant_customers.sql` | `CASE WHEN`, `SUM() OVER ()` |

## Performance

A partial index on purchase events and nine materialized views. Full benchmark in [`reports/performance.md`](reports/performance.md).

| Query | Baseline | Partial index | Materialized view |
| --- | --- | --- | --- |
| Q1a global funnel | 28.9 s | | 11 ms |
| Q4 time to first purchase | 24.4 s | | 1.4 ms |
| Q3 repurchase | 2.2 s | 0.87 s | 1.5 ms |
| Q5 60-day churn | 2.1 s | 0.42 s | 1.3 ms |

`EXPLAIN ANALYZE` showed that full-table queries were limited by disk reads (5.4 GB), not by sorting. An index cannot help them, so their results are stored in materialized views.

## Data quality

All checks are versioned in [`tests/02_data_quality.sql`](tests/02_data_quality.sql) and documented in [`data/sources.md`](data/sources.md).

- 4 event types confirmed, despite a contradiction in the Kaggle documentation.
- 131 negative prices excluded from all analyses.
- `category_code` is empty for 98.3% of rows: categories are identified by `category_id`.
- 42.3% of rows have no brand: grouped as "unknown".
- A promotional peak on 21-29 Nov 2019 (record: 270,074 events on 22 Nov) is flagged in the retention analysis.

---

## Stack

| Layer | Tools |
| --- | --- |
| Database | PostgreSQL 16 in Docker |
| Analysis | SQL: CTE, window functions, percentiles, materialized views, partial index |
| Quality | `sqlfluff` linter, versioned control queries |
| Dashboard | Streamlit, Plotly, pandas |
| Deployment | Streamlit Community Cloud |

## Project structure

```
├── app.py                    # Streamlit dashboard
├── data/
│   ├── raw/                  # raw CSV files (ignored by Git)
│   ├── processed/            # aggregated CSV exports read by the dashboard
│   └── sources.md            # data source, license and quality rules
├── reports/
│   ├── business_recommendations.md
│   └── performance.md
├── sql/                      # schema, load, index and materialized views
├── src/                      # one business question per file
├── tests/                    # row counts and data quality checks
├── visualizations/           # dashboard screenshots
├── docker-compose.yml
└── requirements.txt
```

## Data

Data: eCommerce Events History in Cosmetics Shop (Kaggle, user mkechinov), collected by the Open CDP project of REES46 Marketing Platform. 20,692,840 events, 1 Oct 2019 to 29 Feb 2020, timestamps in UTC.

**Limits:** no traffic source in the data, a shop located outside the Antilles, and data from 2019-2020. See the [memo](reports/business_recommendations.md#6-limits) for the full list.

![Retention tab of the dashboard](visualizations/dashboard_retention.png)

---

## Contact

**Mégane Ladjyn**, Data Marketing Analyst, Guadeloupe
[LinkedIn](https://www.linkedin.com/in/megane-ladjyn) · [GitHub](https://github.com/meganemmladjyn-cmyk)
