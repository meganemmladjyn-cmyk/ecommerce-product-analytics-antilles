-- Q1a : funnel global, utilisateurs distincts par étape.
WITH stat_total_events AS (
    SELECT
        COUNT(DISTINCT user_id) FILTER (WHERE event_type = 'view') AS total_user_view,
        COUNT(DISTINCT user_id) FILTER (WHERE event_type = 'cart') AS total_user_cart,
        COUNT(DISTINCT user_id) FILTER (WHERE event_type = 'purchase') AS total_user_purchase
    FROM events
    WHERE price >= 0
)
SELECT
    total_user_view,
    total_user_cart,
    total_user_purchase,
    ROUND(100.0 * total_user_cart/ total_user_view, 1)              AS view_rate_price_cart,
    ROUND(100.0 * total_user_purchase/ total_user_cart, 1)          AS cart_to_purchase_rate
FROM stat_total_events;



-- Q1b : funnel des 10 catégories les plus vues
WITH stat_category AS (
    SELECT
            category_id,
            COUNT(DISTINCT user_id) FILTER (WHERE event_type = 'view')     AS viewers,
            COUNT(DISTINCT user_id) FILTER (WHERE event_type = 'cart')     AS carters,
            COUNT(DISTINCT user_id) FILTER (WHERE event_type = 'purchase') AS buyers
    FROM events
    WHERE price >= 0
    GROUP BY category_id
),
rank_viewer AS(
    SELECT
        category_id,
        viewers,
        carters,
        buyers,
        DENSE_RANK() OVER (ORDER BY viewers DESC) AS view_rank
    FROM stat_category 
)
SELECT
    view_rank,
    category_id,
    viewers,
    carters,
    buyers,
    ROUND(100.0 * carters/NULLIF(viewers, 0), 1)         AS view_to_cart_rate,
    ROUND(100.0 * buyers/NULLIF(carters, 0), 1)          AS cart_to_purchase_rate 
FROM rank_viewer 
WHERE view_rank <= 10
ORDER BY view_rank ASC;

-- Q1c : funnel des 10 marques les plus vues
WITH stat_brand AS (
    SELECT
        COALESCE(brand, 'unknown')                                      AS brand,
        COUNT(DISTINCT user_id) FILTER (WHERE event_type = 'view')     AS viewers,
        COUNT(DISTINCT user_id) FILTER (WHERE event_type = 'cart')     AS carters,
        COUNT(DISTINCT user_id) FILTER (WHERE event_type = 'purchase') AS buyers
    FROM events
    WHERE price >= 0
    GROUP BY brand
),
rank_viewer AS (
    SELECT
        brand,
        viewers,
        carters,
        buyers,
        DENSE_RANK()OVER (ORDER BY viewers DESC)  AS view_rank
    FROM stat_brand
)
SELECT
    view_rank,
    brand,
    viewers,
    carters,
    buyers,
    ROUND(100.0 * carters/NULLIF(viewers, 0), 1)         AS view_to_cart_rate,
    ROUND(100.0 * buyers/NULLIF(carters, 0), 1)          AS cart_to_purchase_rate
FROM rank_viewer
WHERE view_rank <= 10
ORDER BY view_rank ASC;

