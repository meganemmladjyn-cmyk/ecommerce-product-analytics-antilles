-- Q5 : clients perdus à 60 jours, par mois d'acquisition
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
    DATE_TRUNC('month', order_time)                                       AS month_order_time, 
    COUNT(user_id)                                                        AS buyers,
    COUNT(user_id) FILTER (WHERE next_order_time <= order_time + INTERVAL '60 days') AS customer_repeat,
    COUNT(user_id) FILTER (WHERE next_order_time IS NULL OR next_order_time > order_time + INTERVAL '60 days')                                                AS lost_customer,
    ROUND(100.0 * COUNT(user_id) FILTER (WHERE next_order_time IS NULL OR next_order_time > order_time + INTERVAL '60 days')/ NULLIF(COUNT(user_id), 0) , 1) AS lost_rate
FROM ranked
WHERE order_number = 1
    AND order_time < '2020-01-01'
GROUP BY month_order_time
ORDER BY month_order_time ASC;