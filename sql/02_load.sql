-- Vidage de la table avant chargement
TRUNCATE events RESTART IDENTITY;

-- Chargement d'octobre 2019
COPY events (event_time, event_type, product_id, category_id, category_code,
             brand, price, user_id, user_session)
FROM '/data/raw/2019-Oct.csv'
WITH (FORMAT csv, HEADER true);

-- Chargement de novembre 2019
COPY events (event_time, event_type, product_id, category_id, category_code,
             brand, price, user_id, user_session)
FROM '/data/raw/2019-Nov.csv'
WITH (FORMAT csv, HEADER true);

-- Chargement de décembre 2019
COPY events (event_time, event_type, product_id, category_id, category_code,
             brand, price, user_id, user_session)
FROM '/data/raw/2019-Dec.csv'
WITH (FORMAT csv, HEADER true);

-- Chargement de janvier 2020
COPY events (event_time, event_type, product_id, category_id, category_code,
             brand, price, user_id, user_session)
FROM '/data/raw/2020-Jan.csv'
WITH (FORMAT csv, HEADER true);

-- Chargement de février 2020
COPY events (event_time, event_type, product_id, category_id, category_code,
             brand, price, user_id, user_session)
FROM '/data/raw/2020-Feb.csv'
WITH (FORMAT csv, HEADER true);