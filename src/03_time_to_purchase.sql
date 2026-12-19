-- Q4 : délai et nombre de sessions avant le premier achat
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
    FROM buyers AS b
    INNER JOIN events AS e
        ON
            b.user_id = e.user_id
            AND b.first_purchase >= e.event_time
            AND e.price >= 0
    GROUP BY b.user_id, b.first_event, b.first_purchase
)

-- Étage 3 : synthèse en percentiles
SELECT
    COUNT(user_id)                                                                       AS buyers,
    ROUND((PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY hours_to_purchase))::numeric, 1) AS p25_hours_to_purchase,
    ROUND((PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY hours_to_purchase))::numeric, 1) AS median_hours_to_purchase,
    ROUND((PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY hours_to_purchase))::numeric, 1) AS p75_hours_to_purchase,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY sessions_to_purchase)                   AS median_sessions_to_purchase
FROM buyer_paths;
