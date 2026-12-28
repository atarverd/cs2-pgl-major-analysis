-- Profiling raw.players
-- Issues found: PL-01 to PL-06 (see docs/05-data-profiling-report.md)


-- 1. Row count
SELECT COUNT(*) FROM raw.players;
-- 160 rows


-- 2. Missing values
SELECT
    COUNT(*) FILTER (WHERE player_id IS NULL)    AS player_id_missing,
    COUNT(*) FILTER (WHERE nickname IS NULL)     AS nickname_missing,
    COUNT(*) FILTER (WHERE real_name IS NULL)    AS real_name_missing,
    COUNT(*) FILTER (WHERE country IS NULL)      AS country_missing,
    COUNT(*) FILTER (WHERE age IS NULL)          AS age_missing,
    COUNT(*) FILTER (WHERE birth_date IS NULL)   AS birth_date_missing,
    COUNT(*) FILTER (WHERE current_team IS NULL) AS current_team_missing,
    COUNT(*) FILTER (WHERE profile_url IS NULL)  AS profile_url_missing
FROM raw.players;
-- country 4, birth_date 1, current_team 2, others 0

SELECT *
FROM raw.players
WHERE country IS NULL OR birth_date IS NULL OR current_team IS NULL;
-- current_team: 20939, 22182 have no team right now, this is fine
-- birth_date: 25510 has no birth date on HLTV too, so I keep it NULL
-- country: 4 players -> PL-02

-- can I find the country somewhere else? event_teams has a country column
SELECT DISTINCT p.player_id, p.nickname, e.player_country
FROM raw.players p
JOIN raw.event_teams e ON e.player_id = p.player_id
WHERE p.country IS NULL;
-- yes: 11840 Russia, 19230 Russia, 23397 Sweden, 24177 Russia
-- fix: take the country from event_teams

-- real_name: no NULLs, but are there fake values?
SELECT player_id, nickname, real_name
FROM raw.players
WHERE real_name NOT LIKE '% %';
-- 3 rows: '-', '-', 'unknown' -> PL-06
-- fix: change them to NULL


-- 3. Duplicates
SELECT COUNT(*), COUNT(DISTINCT player_id) FROM raw.players;
-- 160 rows but 157 player ids

SELECT *
FROM raw.players
WHERE player_id IN (
    SELECT player_id FROM raw.players GROUP BY player_id HAVING COUNT(*) > 1
)
ORDER BY player_id;
-- 3 players are there 2 times. The rows are the same, only the nickname is
-- written differently: FL1T / fl1t, EmiliaQAQ / emiliaqaq, xelex / XELEX -> PL-01

-- which nickname is right? look how the name is written in the stats
SELECT player_id, player_name, COUNT(*)
FROM raw.player_map_stats
WHERE player_id IN ('12732', '22922', '24457')
GROUP BY player_id, player_name;
-- 12732 FL1T (36), 22922 EmiliaQAQ (33), 24457 xelex (42)
-- fix: keep the row with this nickname

-- profile_url should be unique and contain the player_id
SELECT COUNT(DISTINCT profile_url) FROM raw.players;
-- 157, same as player ids

SELECT player_id, profile_url
FROM raw.players
WHERE profile_url NOT LIKE '%/player/' || player_id || '/%';
-- 0 rows


-- 4. Formats
-- player_id should be only numbers
SELECT player_id FROM raw.players WHERE player_id !~ '^[0-9]+$';
-- 0 rows

-- age should look like '22 years'
SELECT player_id, age FROM raw.players WHERE age NOT LIKE '% years';
-- 6 rows have only the number, like '19' -> PL-03
-- fix: remove ' years' and make it a number

-- birth_date should look like '8 June 2004'
SELECT player_id, birth_date
FROM raw.players
WHERE birth_date LIKE '%.%' OR birth_date LIKE '%-%';
-- 10 rows: 5 like '21.04.2002', 5 like '2000-06-15' -> PL-04
-- fix: convert all 3 formats to a date

-- age range
SELECT MIN(REPLACE(age, ' years', '')::int), MAX(REPLACE(age, ' years', '')::int)
FROM raw.players;
-- 17 to 36, looks ok


-- 5. Countries and teams
SELECT country, COUNT(*) FROM raw.players GROUP BY country ORDER BY country;
-- 40 countries, no different spellings

SELECT current_team, COUNT(*) FROM raw.players GROUP BY current_team ORDER BY current_team;
-- 35 teams, no different spellings


-- 6. Players in other tables but not here
SELECT DISTINCT s.player_id, s.player_name
FROM raw.player_map_stats s
LEFT JOIN raw.players p ON p.player_id = s.player_id
WHERE p.player_id IS NULL;
-- 3 players: 7322 apEX, 7938 XANTARES, 12018 TeSeS -> PL-05

SELECT player_id, player_nickname, player_country, team_name
FROM raw.event_teams
WHERE player_id IN ('7322', '7938', '12018');
-- they are in event_teams, so they played at the tournament
-- fix: add them from event_teams (id, nickname, country), the other columns stay NULL
