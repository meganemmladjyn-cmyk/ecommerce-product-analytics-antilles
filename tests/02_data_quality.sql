-- Q1 : types d'événements et volume de chacun
SELECT
    event_type,
    COUNT(id) AS total_events
FROM events
GROUP BY event_type
ORDER BY total_events DESC;

-- Q2 : contrôle des prix (négatifs, nuls, absents, minimum, maximum)
SELECT
    COUNT(id) FILTER (WHERE price < 0)      AS negative_prices,
    COUNT(id) FILTER (WHERE price = 0)      AS zero_prices,
    COUNT(id) FILTER (WHERE price IS NULL)  AS missing_prices,
    MIN(price)                              AS min_price,
    MAX(price)                              AS max_price
FROM events;

-- Q3 : prix anormaux par type d'événement
SELECT
    event_type,
    COUNT(id) FILTER (WHERE price < 0) AS negative_prices,
    COUNT(id) FILTER (WHERE price = 0) AS zero_prices
FROM events
GROUP BY event_type;

-- Q4 : marques et catégories manquantes, en nombre et en pourcentage
SELECT
    COUNT(id) FILTER (WHERE brand IS NULL)                                       AS missing_brand,
    ROUND(100.0 * COUNT(id) FILTER (WHERE brand IS NULL) / COUNT(id), 1)         AS missing_brand_pct,
    COUNT(id) FILTER (WHERE category_code IS NULL)                               AS missing_category_code,
    ROUND(100.0 * COUNT(id) FILTER (WHERE category_code IS NULL) / COUNT(id), 1) AS missing_category_code_pct
FROM events;

-- Q5 : category_id vides, nombre de catégories et de marques distinctes
SELECT
    COUNT(id) FILTER (WHERE category_id IS NULL) AS missing_category_id,
    COUNT(DISTINCT category_id)                  AS distinct_categories,
    COUNT(DISTINCT brand)                        AS distinct_brands
FROM events;

-- Q6 : les 10 jours les plus chargés, en événements et en utilisateurs uniques
SELECT
    event_time::date        AS event_date,
    COUNT(id)               AS total_events,
    COUNT(DISTINCT user_id) AS unique_users
FROM events
GROUP BY event_time::date
ORDER BY total_events DESC
LIMIT 10;