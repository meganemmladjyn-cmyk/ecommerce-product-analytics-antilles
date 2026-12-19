-- Q6 : clients dormants réactivables, par segment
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
    COUNT(user_id)                                                 AS total_buyer,
    ROUND(100.0 * COUNT(user_id) / SUM(COUNT(user_id)) OVER (), 1) AS segment_share
FROM segments
GROUP BY segment
ORDER BY total_buyer DESC;
