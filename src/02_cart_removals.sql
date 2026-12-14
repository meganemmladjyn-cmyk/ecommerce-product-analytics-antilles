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


