-- Q2 : poids des retraits dans les paniers non convertis
WITH pairs AS (
    -- Niveau 1 : une ligne par couple client-produit
    SELECT
        user_id,
        product_id,
        COUNT(*) FILTER (WHERE event_type = 'cart')             AS cart_events,
        COUNT(*) FILTER (WHERE event_type = 'purchase')         AS purchase_events,
        COUNT(*) FILTER (WHERE event_type = 'remove_from_cart') AS removal_events
    FROM events
    WHERE price >= 0
      AND event_type IN ('cart', 'purchase', 'remove_from_cart')
    GROUP BY user_id, product_id
),
summary AS (
    -- Niveau 2 : comptage des couples passés au panier
    SELECT
        COUNT(*)                                                             AS carted_pairs,
        COUNT(*) FILTER (WHERE purchase_events > 0)                          AS converted_pairs,
        COUNT(*) FILTER (WHERE purchase_events = 0)                          AS unconverted_pairs,
        COUNT(*) FILTER (WHERE purchase_events = 0 AND removal_events > 0)   AS unconverted_with_removal,
        COUNT(*) FILTER (WHERE purchase_events > 0 AND removal_events > 0)   AS converted_with_removal
    FROM pairs
    WHERE cart_events > 0
)
-- Niveau 3 : le rapport final
SELECT
    carted_pairs,
    converted_pairs,
    unconverted_pairs,
    ROUND(100.0 * converted_pairs / NULLIF(carted_pairs, 0), 1)                AS cart_conversion_rate,
    ROUND(100.0 * unconverted_with_removal / NULLIF(unconverted_pairs, 0), 1)  AS removal_rate_unconverted,
    ROUND(100.0 * converted_with_removal / NULLIF(converted_pairs, 0), 1)      AS removal_rate_converted
FROM summary;

-- Q4 : délai et nombre de sessions avant le premier achat
WITH buyers AS (
    -- Étage 1 : premier événement et premier achat de chaque acheteur
    SELECT
        user_id,
        MIN(event_time)                                       AS first_event,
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
    COUNT(user_id)                                                                          AS buyers,
    ROUND((PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY hours_to_purchase))::numeric, 1)   AS p25_hours_to_purchase,
    ROUND((PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY hours_to_purchase))::numeric, 1)   AS median_hours_to_purchase,
    ROUND((PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY hours_to_purchase))::numeric, 1)   AS p75_hours_to_purchase,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY sessions_to_purchase)                     AS median_sessions_to_purchase
FROM buyer_paths;
