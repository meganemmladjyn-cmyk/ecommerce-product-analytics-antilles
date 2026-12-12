-- Q1 :Types d'événements et volume de chacun
SELECT
    event_type,
    COUNT(id)       AS total_events
FROM events
GROUP BY event_type
ORDER BY total_events DESC;

--Q2 : nombre total de lignes et nombre d'achats
SELECT
    COUNT(id) FILTER (WHERE price < 0) AS total_prix_negatif,                                     
    COUNT(id) FILTER (WHERE price = 0) AS total_prix_zero,
    COUNT(id) FILTER (WHERE price IS NULL) AS total_prix_absent,
    MIN(price)                             AS prix_minimum,
    MAX(price)                             AS prix_maximum
FROM events;

-- Q3: prix anormaux par type d'événement
SELECT
    event_type,
    COUNT(id) FILTER (WHERE price < 0) AS total_prix_negatif,
    COUNT(id) FILTER (WHERE price = 0) AS total_prix_zero
FROM events
GROUP BY event_type;

-- Q4 : marques et catégories manquantes, en nombre et en pourcentage
SELECT
    COUNT(id) FILTER (WHERE brand IS NULL)      AS total_marque_null,
    ROUND(100.0*COUNT(id) FILTER (WHERE brand IS NULL) /COUNT(id), 1 ) AS pourcentage_marque_null,
    COUNT(id) FILTER (WHERE category_code IS NULL)      AS total_categorie_null,
    ROUND(100.0*COUNT(id) FILTER (WHERE category_code IS NULL) /COUNT(id), 1 ) AS pourcentage_category_null
FROM events;

---- Q5 : category_id vides, nombre de catégories et de marques distinctes
SELECT
    COUNT(id) FILTER (WHERE category_id IS NULL)     AS total_categorie_id_null,
    COUNT(DISTINCT category_id)                     AS total_categorie_id_unique,
    COUNT(DISTINCT brand)                           AS total_marque_unique
FROM events;

-- Q6 : les 10 jours les plus chargés, en événements et en utilisateurs uniques
SELECT
    event_time::date        AS date_evenement,
    COUNT(id)               AS total_evenement,
    COUNT(DISTINCT user_id) AS total_utilisateur_unique
FROM events
GROUP BY event_time::date
ORDER BY total_evenement DESC
LIMIT 10; 