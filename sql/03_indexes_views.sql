-- Index partiel sur les achats, pour les requêtes Q3 et Q5
CREATE INDEX IF NOT EXISTS idx_events_purchases
    ON events (user_id, user_session, event_time)
    WHERE event_type = 'purchase' AND price >= 0;


-- Vue 1 : funnel global
DROP MATERIALIZED VIEW IF EXISTS mv_funnel_global;
CREATE MATERIALIZED VIEW mv_funnel_global AS
WITH stat_total_events AS (
    SELECT
        COUNT(DISTINCT user_id) FILTER (WHERE event_type = 'view')     AS total_user_view,
        COUNT(DISTINCT user_id) FILTER (WHERE event_type = 'cart')     AS total_user_cart,
        COUNT(DISTINCT user_id) FILTER (WHERE event_type = 'purchase') AS total_user_purchase
    FROM events
    WHERE price >= 0
)
SELECT
    total_user_view,
    total_user_cart,
    total_user_purchase,
    ROUND(100.0 * total_user_cart / total_user_view, 1)     AS view_to_cart_rate,
    ROUND(100.0 * total_user_purchase / total_user_cart, 1) AS cart_to_purchase_rate
FROM stat_total_events;


-- Vue 2 : funnel des 10 catégories les plus vues
DROP MATERIALIZED VIEW IF EXISTS mv_funnel_by_category;
CREATE MATERIALIZED VIEW mv_funnel_by_category AS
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
rank_viewer AS (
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
    ROUND(100.0 * carters / NULLIF(viewers, 0), 1) AS view_to_cart_rate,
    ROUND(100.0 * buyers / NULLIF(carters, 0), 1)  AS cart_to_purchase_rate
FROM rank_viewer
WHERE view_rank <= 10
ORDER BY view_rank ASC;


-- Vue 3 : funnel des 10 marques les plus vues
DROP MATERIALIZED VIEW IF EXISTS mv_funnel_by_brand;
CREATE MATERIALIZED VIEW mv_funnel_by_brand AS
WITH stat_brand AS (
    SELECT
        COALESCE(brand, 'unknown')                                     AS brand,
        COUNT(DISTINCT user_id) FILTER (WHERE event_type = 'view')     AS viewers,
        COUNT(DISTINCT user_id) FILTER (WHERE event_type = 'cart')     AS carters,
        COUNT(DISTINCT user_id) FILTER (WHERE event_type = 'purchase') AS buyers
    FROM events
    WHERE price >= 0
    GROUP BY COALESCE(brand, 'unknown')
),
rank_viewer AS (
    SELECT
        brand,
        viewers,
        carters,
        buyers,
        DENSE_RANK() OVER (ORDER BY viewers DESC) AS view_rank
    FROM stat_brand
)
SELECT
    view_rank,
    brand,
    viewers,
    carters,
    buyers,
    ROUND(100.0 * carters / NULLIF(viewers, 0), 1) AS view_to_cart_rate,
    ROUND(100.0 * buyers / NULLIF(carters, 0), 1)  AS cart_to_purchase_rate
FROM rank_viewer
WHERE view_rank <= 10
ORDER BY view_rank ASC;


-- Vue 4 : poids des retraits dans les paniers non convertis
DROP MATERIALIZED VIEW IF EXISTS mv_cart_removals;
CREATE MATERIALIZED VIEW mv_cart_removals AS
WITH pairs AS (
    -- Niveau 1 : une ligne par couple client-produit
    SELECT
        user_id,
        product_id,
        COUNT(id) FILTER (WHERE event_type = 'cart')             AS cart_events,
        COUNT(id) FILTER (WHERE event_type = 'purchase')         AS purchase_events,
        COUNT(id) FILTER (WHERE event_type = 'remove_from_cart') AS removal_events
    FROM events
    WHERE price >= 0
      AND event_type IN ('cart', 'purchase', 'remove_from_cart')
    GROUP BY user_id, product_id
),
summary AS (
    -- Niveau 2 : comptage des couples passés au panier
    SELECT
        COUNT(user_id)                                                           AS carted_pairs,
        COUNT(user_id) FILTER (WHERE purchase_events > 0)                        AS converted_pairs,
        COUNT(user_id) FILTER (WHERE purchase_events = 0)                        AS unconverted_pairs,
        COUNT(user_id) FILTER (WHERE purchase_events = 0 AND removal_events > 0) AS unconverted_with_removal,
        COUNT(user_id) FILTER (WHERE purchase_events > 0 AND removal_events > 0) AS converted_with_removal
    FROM pairs
    WHERE cart_events > 0
)
-- Niveau 3 : le rapport final
SELECT
    carted_pairs,
    converted_pairs,
    unconverted_pairs,
    ROUND(100.0 * converted_pairs / NULLIF(carted_pairs, 0), 1)               AS cart_conversion_rate,
    ROUND(100.0 * unconverted_with_removal / NULLIF(unconverted_pairs, 0), 1) AS removal_rate_unconverted,
    ROUND(100.0 * converted_with_removal / NULLIF(converted_pairs, 0), 1)     AS removal_rate_converted
FROM summary;


-- Vue 5 : délai et nombre de sessions avant le premier achat
DROP MATERIALIZED VIEW IF EXISTS mv_time_to_purchase;
CREATE MATERIALIZED VIEW mv_time_to_purchase AS
WITH buyers AS (
    -- Étage 1 : premier événement et premier achat de chaque acheteur
    SELECT
        user_id,
        MIN(event_time)                                        AS first_event,
        MIN(event_time) FILTER (WHERE event_type = 'purchase') AS first_purchase
    FROM events
    WHERE price >= 0
    GROUP BY user_id
    HAVING COUNT(id) FILTER (WHERE event_type = 'purchase') > 0
),
buyer_paths AS (
    -- Étage 2 : délai en heures et sessions jusqu'au premier achat inclus
    SELECT
        b.user_id,
        EXTRACT(EPOCH FROM (b.first_purchase - b.first_event)) / 3600 AS hours_to_purchase,
        COUNT(DISTINCT e.user_session)                                AS sessions_to_purchase
    FROM buyers b
    JOIN events e
      ON e.user_id = b.user_id
     AND e.event_time <= b.first_purchase
     AND e.price >= 0
    GROUP BY b.user_id, b.first_event, b.first_purchase
)
-- Étage 3 : synthèse en percentiles
SELECT
    COUNT(user_id)                                                                        AS buyers,
    ROUND((PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY hours_to_purchase))::numeric, 1) AS p25_hours_to_purchase,
    ROUND((PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY hours_to_purchase))::numeric, 1) AS median_hours_to_purchase,
    ROUND((PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY hours_to_purchase))::numeric, 1) AS p75_hours_to_purchase,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY sessions_to_purchase)                   AS median_sessions_to_purchase
FROM buyer_paths;


-- Vue 6 : réachat, délai entre 1re et 2e commande
DROP MATERIALIZED VIEW IF EXISTS mv_repurchase;
CREATE MATERIALIZED VIEW mv_repurchase AS
WITH orders AS (
    -- Une ligne par commande (session contenant au moins un achat)
    SELECT
        user_id,
        user_session,
        MIN(event_time) AS order_time
    FROM events
    WHERE event_type = 'purchase'
      AND price >= 0
      AND user_session IS NOT NULL
    GROUP BY user_id, user_session
),
ranked AS (
    -- Numéro de la commande et date de la suivante, par client
    SELECT
        user_id,
        order_time,
        ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY order_time)     AS order_number,
        LEAD(order_time) OVER (PARTITION BY user_id ORDER BY order_time) AS next_order_time
    FROM orders
)
SELECT
    COUNT(user_id)                                                       AS buyers,
    COUNT(next_order_time)                                               AS repeat_buyers,
    ROUND(100.0 * COUNT(next_order_time) / NULLIF(COUNT(user_id), 0), 1) AS repeat_rate,
    ROUND((PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY EXTRACT(EPOCH FROM (next_order_time - order_time)) / 86400))::numeric, 1) AS p25_days_to_second_order,
    ROUND((PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY EXTRACT(EPOCH FROM (next_order_time - order_time)) / 86400))::numeric, 1) AS median_days_to_second_order,
    ROUND((PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY EXTRACT(EPOCH FROM (next_order_time - order_time)) / 86400))::numeric, 1) AS p75_days_to_second_order
FROM ranked
WHERE order_number = 1;


-- Vue 7 : clients perdus à 60 jours, par mois d'acquisition
DROP MATERIALIZED VIEW IF EXISTS mv_churn;
CREATE MATERIALIZED VIEW mv_churn AS
WITH orders AS (
    -- Une ligne par commande (session contenant au moins un achat)
    SELECT
        user_id,
        user_session,
        MIN(event_time) AS order_time
    FROM events
    WHERE event_type = 'purchase'
      AND price >= 0
      AND user_session IS NOT NULL
    GROUP BY user_id, user_session
),
ranked AS (
    -- Numéro de la commande et date de la suivante, par client
    SELECT
        user_id,
        order_time,
        ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY order_time)     AS order_number,
        LEAD(order_time) OVER (PARTITION BY user_id ORDER BY order_time) AS next_order_time
    FROM orders
)
SELECT
    DATE_TRUNC('month', order_time)                                                                            AS month_order_time,
    COUNT(user_id)                                                                                             AS buyers,
    COUNT(user_id) FILTER (WHERE next_order_time <= order_time + INTERVAL '60 days')                           AS customer_repeat,
    COUNT(user_id) FILTER (WHERE next_order_time IS NULL OR next_order_time > order_time + INTERVAL '60 days') AS lost_customer,
    ROUND(100.0 * COUNT(user_id) FILTER (WHERE next_order_time IS NULL OR next_order_time > order_time + INTERVAL '60 days')
          / NULLIF(COUNT(user_id), 0), 1)                                                                     AS lost_rate
FROM ranked
WHERE order_number = 1
  AND order_time < '2020-01-01'
GROUP BY month_order_time
ORDER BY month_order_time ASC;


-- Vue 8 : clients dormants réactivables, par segment
DROP MATERIALIZED VIEW IF EXISTS mv_dormant_segments;
CREATE MATERIALIZED VIEW mv_dormant_segments AS
WITH buyer_activity AS (
    SELECT
        user_id,
        MAX(event_time) FILTER (WHERE event_type = 'purchase') AS last_purchase,
        COUNT(id) FILTER (WHERE event_time >= '2020-02-01')    AS recent_events
    FROM events
    WHERE price >= 0
    GROUP BY user_id
    HAVING COUNT(id) FILTER (WHERE event_type = 'purchase') >= 1
),
segments AS (
    SELECT
        user_id,
        last_purchase,
        recent_events,
        CASE
            WHEN last_purchase >= '2020-01-01' THEN 'active'
            WHEN recent_events >= 1 THEN 'dormant_reactivable'
            ELSE 'dormant_inactive'
        END AS segment
    FROM buyer_activity
)
SELECT
    segment,
    COUNT(user_id)                                                AS total_buyer,
    ROUND(100.0 * COUNT(user_id) / SUM(COUNT(user_id)) OVER (), 1) AS segment_share
FROM segments
GROUP BY segment
ORDER BY total_buyer DESC;


-- Vue 9 : activité quotidienne, triée par date
DROP MATERIALIZED VIEW IF EXISTS mv_daily_activity;
CREATE MATERIALIZED VIEW mv_daily_activity AS
SELECT
    event_time::date        AS event_date,
    COUNT(id)               AS total_events,
    COUNT(DISTINCT user_id) AS unique_users
FROM events
GROUP BY event_time::date
ORDER BY event_date ASC;