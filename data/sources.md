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

## Data quality

TBD : event types, negative prices, missing brands and categories,
late-November spike.