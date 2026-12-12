# Data sources

## eCommerce Events History in Cosmetics Shop

- **Source:** Kaggle dataset by user mkechinov
- **Collected by:** Open CDP project of REES46 Marketing Platform
- **Links:** https://www.kaggle.com/datasets/mkechinov/ecommerce-events-history-in-cosmetics-shop?resource=download&select=2020-Jan.csv
- **License:** free to use, provided the Kaggle page and REES46 are cited
- **Downloaded:** 2026-12-09
- **Storage:** `data/raw/` (ignored by Git, never pushed)

> Data: eCommerce Events History in Cosmetics Shop (Kaggle, user mkechinov),
> collected by the Open CDP project of REES46 Marketing Platform.

## Files

| File | Events |
| --- | --- |
| 2019-Oct.csv | 4,102,283 |
| 2019-Nov.csv | 4,635,837 |
| 2019-Dec.csv | 3,533,286 |
| 2020-Jan.csv | 4,264,752 |
| 2020-Feb.csv | 4,156,682 |
| **Total** | **20,692,840** |

- **Period:** 2019-10-01 00:00:00 UTC to 2020-02-29 23:59:59 UTC
- **Columns (9):** event_time, event_type, product_id, category_id,
  category_code, brand, price, user_id, user_session

## Framing

The client is fictional: an online cosmetics shop in the French Antilles.
The data comes from a real shop outside the Antilles.

## Data quality (checked 2026-12-11, queries in tests/02_data_quality.sql)

| Check | Result | Treatment |
| --- | --- | --- |
| Event types | 4: view 9,657,821 · cart 5,768,333 · remove_from_cart 3,979,679 · purchase 1,287,007 | Kaggle table (purchase only) is wrong, its text is right |
| Negative prices | 131 rows (126 purchases), min −79.37 | Kept in table, excluded from all analyses |
| Zero prices | 104,157 rows (1 purchase) | Kept in funnel counts, excluded from revenue |
| Missing prices | 0 | None needed |
| Missing brand | 8,757,117 rows (42.3%) | Grouped as "unknown" in brand analyses |
| Missing category_code | 20,339,246 rows (98.3%) | Column unusable, category_id used instead |
| Missing category_id | 0 · 525 distinct categories · 273 distinct brands | category_id is the category key |
| Peak period | 6 of the 10 busiest days fall on 21–29 Nov 2019, max 270,074 events on 22 Nov | Flagged as a promotional window in retention analysis |

Revenue = sum of `price` on purchase events with `price > 0`.