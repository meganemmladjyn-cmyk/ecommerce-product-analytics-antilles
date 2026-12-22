# Business recommendations: where shoppers drop off, and how to bring them back

**Client:** an online cosmetics shop in the French Antilles (fictional framing)
**Data:** 20,692,840 real events from a cosmetics e-shop, Oct 2019 to Feb 2020 (REES46, Kaggle)
**Author:** Mégane Ladjyn, Data Marketing Analyst
**Live dashboard:** [cosmetics-funnel-antilles.streamlit.app](https://cosmetics-funnel-antilles.streamlit.app/)

---

## 1. Context

The shop's digital team asked two questions. Where do visitors drop off before buying? Do buyers come back after their first order?

The analysis covers 1,597,754 visitors and 110,518 buyers over five months. Every figure below comes from a versioned SQL query in `src/`. No figure is estimated.

---

## 2. Three priority findings

### Finding 1: the leak happens before the cart, on a few high-traffic categories

**75% of visitors never add a product to cart.**

- 24.9% of visitors add to cart. 27.7% of those who add to cart then buy.
- Three of the ten most viewed categories convert below 18% from view to cart (14.1%, 16.5% and 18.0%). The best one reaches 73.0%.
- Four highly viewed brands stay below 30%: Jessnail 22.2%, Kapous 23.6%, Concept 27.7%, Estel 29.6%.
- Once a product is in the cart, purchase rates are stable: 26.6% to 42.4% across categories.

*Source: `src/01_funnel.sql` (Q1a, Q1b, Q1c).*

### Finding 2: a cart removal signals an unfinished purchase

**57.8% of abandoned carts contain a removal, against 15.1% of purchased carts.**

- 4,479,276 customer-product pairs reached the cart. 25.2% were bought.
- A removal is almost 4 times more frequent when the purchase does not happen.
- Two readings are possible. The shopper gives up. Or the shopper uses the cart as a "save for later" list, which the site may lack.

*Source: `src/02_cart_removals.sql` (Q2).*

### Finding 3: retention is the weak point, but a reserve of customers exists

**Only 21.1% of buyers place a second order.**

- Half of repeat buyers come back within 22.1 days. Three quarters within 45.6 days.
- 60 days after a first order, 73.3% of October customers are lost, 80.4% for November, 84.4% for December.
- The November promotion recruited the most customers (26,761), but kept fewer of them than October.
- On 29 Feb 2020, 7,864 buyers (7.1%) are dormant but still visit the shop.

*Source: `src/04_repurchase.sql` (Q3), `src/05_churn.sql` (Q5), `src/06_dormant_customers.sql` (Q6).*

---

## 3. Recommendations

| # | SQL finding | Action | Owner | Primary KPI | Test | Effort | Expected impact |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 3 top categories below 18% view → cart | Rework the product pages of these categories: photos, shade guides, reviews | Site + merchandising | View → cart rate per category | A/B test: new page vs current page | Medium | High: these categories draw the most visitors |
| 2 | Removal in 57.8% of abandoned carts | A: add a "save for later" list. B: send a reminder after a removal | Product + CRM | Share of removed products bought within 14 days | A/B/control test | A: high, B: low | High if the cart is used as a wish list |
| 3 | Median time to 1st purchase: 5.4 h, 25% take more than 10 days | Abandoned cart reminder timed on real buying rhythm | CRM | Recovered cart rate | Reminder at 1 h vs 24 h | Low | Medium |
| 4 | 21.1% repeat rate, median 22.1 days to 2nd order | Post-purchase sequence at D+7 and D+21: routine tips, refill reminder, community content | CRM + social | Repeat rate at 30 and 60 days | With vs without sequence | Medium | High: retention is the weakest stage |
| 5 | 7,864 dormant buyers still visit | Targeted campaign on the category they browse: new arrivals or sample offer | CRM | Reactivation rate within 30 days | Offer vs content only | Low | Medium: small but warm audience |
| 6 | 4 popular brands below 30% view → cart | Comparison content or targeted promotion on these brands | Marketing | View → cart rate per brand | Promotion vs content only | Low | Medium |

---

## 4. Test plan for the three priorities

| Test | Hypothesis | Primary metric | Guardrail metric | Duration |
| --- | --- | --- | --- | --- |
| Product pages (rec. 1) | Richer pages raise the view → cart rate in the 3 weak categories | View → cart rate per category | Return rate on these products | Until the sample size set by a power calculation on the current rate is reached |
| After-removal journey (rec. 2) | Shoppers who remove a product still intend to buy it | Share of removed products bought within 14 days | Email unsubscribe rate | Same rule |
| Post-purchase sequence (rec. 4) | Contact at D+7 and D+21 brings the second order forward | Repeat rate at 60 days | Unsubscribe rate, discount cost per order | 60 days of observation after the first order |

Each test keeps a control group. No result is read before the planned sample size is reached.

---

## 5. 30/60/90-day roadmap

| Horizon | Actions |
| --- | --- |
| **30 days** | Launch the abandoned cart reminder test (rec. 3). Launch the dormant buyer campaign (rec. 5). Audit the product pages of the 3 weak categories. |
| **60 days** | Launch the product page A/B test (rec. 1) and the after-removal test (rec. 2). Start the post-purchase sequence (rec. 4). |
| **90 days** | Read the first results. Roll out the winning versions. Add traffic source tracking to measure channels. |

---

## 6. Limits

- **The client is fictional.** The data comes from a real shop outside the Antilles. Antillean buying habits may differ.
- **No traffic source.** The data does not say where visitors come from. Social and email recommendations are hypotheses to test.
- **Timestamps are in UTC, for a shop outside the Antilles.** No local posting time can be derived from them.
- **The data dates from 2019-2020.** Behaviours have changed since then.
- **The window starts on 1 Oct 2019.** For October, a "first order" can be a returning customer. This lowers the October loss rate and may overstate the gap with November.
- **The removal analysis ignores event order.** It shows an association, not a cause.
- **`category_code` is empty for 98.3% of rows.** Categories are identified by `category_id`, without readable names.
- **42.3% of rows have no brand.** Brand results cover only part of the traffic.
- **131 rows with a negative price are excluded.** Their meaning is not documented.
