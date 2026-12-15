# Query performance

Measured on 2026-12-15, PostgreSQL 16 in Docker, 20,692,840 events.

| Query | Baseline | With partial index | Materialized view |
| --- | --- | --- | --- |
| Q1a global funnel | 28.9 s | | 11 ms |
| Q4 time to first purchase | 24.4 s | | 1.4 ms |
| Q2 cart removals | 20.6 s | | 3.0 ms |
| Q1c funnel by brand | 18.2 s | | 1.2 ms |
| Q1b funnel by category | 13.3 s | | 1.2 ms |
| Q6 dormant customers | 10.3 s | | 1.3 ms |
| Q3 repurchase | 2.2 s | 0.87 s | 1.5 ms |
| Q5 60-day churn | 2.1 s | 0.42 s | 1.3 ms |

## What worked and what did not

- **Partial index on purchases** (`idx_events_purchases`): 2.5x to 5x faster on Q3 and Q5, which read only purchase events (6% of rows).
- **Larger `work_mem`** on Q4: no gain. `EXPLAIN ANALYZE` showed the cost came from reading 5.4 GB from disk, not from sorting.
- **No index on full-table queries**: Q1, Q2, Q4 and Q6 read most of the table, so PostgreSQL keeps a sequential scan.
- **Materialized views**: results computed once, read in milliseconds by the dashboard. Refresh with `REFRESH MATERIALIZED VIEW <name>;`.