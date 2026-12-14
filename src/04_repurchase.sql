-- Q3 : réachat, délai entre 1re et 2e commande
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
        ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY order_time) AS order_number,
        LEAD(order_time) OVER (PARTITION BY user_id ORDER BY order_time) AS next_order_time
    FROM orders
)
SELECT
    COUNT(user_id)                                                        AS buyers,
    COUNT(next_order_time)                                                AS repeat_buyers,
    ROUND(100.0 * COUNT(next_order_time) / NULLIF(COUNT(user_id), 0), 1)  AS repeat_rate,
    ROUND((PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY EXTRACT(EPOCH FROM (next_order_time - order_time)) / 86400))::numeric, 1) AS p25_days_to_second_order,
    ROUND((PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY EXTRACT(EPOCH FROM (next_order_time - order_time)) / 86400))::numeric, 1) AS median_days_to_second_order,
    ROUND((PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY EXTRACT(EPOCH FROM (next_order_time - order_time)) / 86400))::numeric, 1) AS p75_days_to_second_order
FROM ranked
WHERE order_number = 1;