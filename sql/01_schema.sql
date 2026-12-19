DROP TABLE IF EXISTS events;
CREATE TABLE events (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    event_time TIMESTAMPTZ NOT NULL,
    event_type VARCHAR(50) NOT NULL,
    product_id INTEGER NOT NULL,
    category_id BIGINT,
    category_code TEXT,
    brand TEXT,
    price NUMERIC(10, 2),
    user_id INTEGER NOT NULL,
    user_session TEXT
);
