-- 03_import_raw.sql
-- Loads the CSV files into the raw tables.
-- The files are read by the PostgreSQL server process (OS user "postgres"),
-- which cannot read ~/Documents, so a copy of data/raw/ lives in /Users/Shared/pgl_major_2026/.
-- Empty cells are loaded as NULL. Safe to re-run: each table is emptied first.

TRUNCATE raw.matches;
COPY raw.matches FROM '/Users/Shared/pgl_major_2026/matches.csv'
    WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

TRUNCATE raw.match_maps;
COPY raw.match_maps FROM '/Users/Shared/pgl_major_2026/match_maps.csv'
    WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

TRUNCATE raw.vetoes;
COPY raw.vetoes FROM '/Users/Shared/pgl_major_2026/vetoes.csv'
    WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

TRUNCATE raw.player_map_stats;
COPY raw.player_map_stats FROM '/Users/Shared/pgl_major_2026/player_map_stats.csv'
    WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

TRUNCATE raw.rounds;
COPY raw.rounds FROM '/Users/Shared/pgl_major_2026/rounds.csv'
    WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

TRUNCATE raw.event_teams;
COPY raw.event_teams FROM '/Users/Shared/pgl_major_2026/event_teams.csv'
    WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

TRUNCATE raw.prizes;
COPY raw.prizes FROM '/Users/Shared/pgl_major_2026/prizes.csv'
    WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

TRUNCATE raw.players;
COPY raw.players FROM '/Users/Shared/pgl_major_2026/players.csv'
    WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

-- check: row counts per table
SELECT 'matches' AS table_name, COUNT(*) AS row_count FROM raw.matches
UNION ALL SELECT 'match_maps', COUNT(*) FROM raw.match_maps
UNION ALL SELECT 'vetoes', COUNT(*) FROM raw.vetoes
UNION ALL SELECT 'player_map_stats', COUNT(*) FROM raw.player_map_stats
UNION ALL SELECT 'rounds', COUNT(*) FROM raw.rounds
UNION ALL SELECT 'event_teams', COUNT(*) FROM raw.event_teams
UNION ALL SELECT 'prizes', COUNT(*) FROM raw.prizes
UNION ALL SELECT 'players', COUNT(*) FROM raw.players;
