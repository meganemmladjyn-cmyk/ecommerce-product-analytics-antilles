SELECT
    COUNT(*)        AS total_ligne,
    MAX(event_time) AS date_plus_recente,
    MIN(event_time) AS date_plus_ancienne
FROM events;

SELECT
    COUNT(*)                        AS total_ligne,
    MAX(event_time)                 AS date_plus_recente,
    MIN(event_time)                 AS date_plus_ancienne,
    DATE_TRUNC('month', event_time) AS mois_evenement
FROM events
GROUP BY mois_evenement
ORDER BY mois_evenement ASC;
