-- Profiling raw.matches
-- Issues found: MA-01 to MA-06 (see docs/05-data-profiling-report.md)


-- 1. Row count
SELECT COUNT(*) FROM raw.matches;
-- 109 rows

SELECT event_id, event_name, COUNT(*)
FROM raw.matches
GROUP BY event_id, event_name;
-- 3 events: 9303 Stage 1 = 33, 9304 Stage 2 = 34, 8302 Stage 3 + playoffs = 42


-- 2. Missing values (main columns)
SELECT
    COUNT(*) FILTER (WHERE match_id IS NULL)       AS match_id_missing,
    COUNT(*) FILTER (WHERE date_unix_ms IS NULL)   AS date_missing,
    COUNT(*) FILTER (WHERE team1_id IS NULL)       AS team1_missing,
    COUNT(*) FILTER (WHERE team2_id IS NULL)       AS team2_missing,
    COUNT(*) FILTER (WHERE team1_maps_won IS NULL) AS score1_missing,
    COUNT(*) FILTER (WHERE team2_maps_won IS NULL) AS score2_missing,
    COUNT(*) FILTER (WHERE winner IS NULL)         AS winner_missing
FROM raw.matches;
-- all 0


-- 3. Duplicates
SELECT COUNT(*), COUNT(DISTINCT match_id) FROM raw.matches;
-- 109 rows but 107 match ids

SELECT match_id, COUNT(*)
FROM raw.matches
GROUP BY match_id
HAVING COUNT(*) > 1;
-- 2400605 and 2400790 appear 2 times

SELECT *
FROM raw.matches
WHERE match_id IN ('2400605', '2400790');
-- the 2 rows are exactly the same -> MA-01, keep one


-- 4. Team names
-- every team_id should have only one name
SELECT team_id, COUNT(DISTINCT team_name), STRING_AGG(DISTINCT team_name, ' | ')
FROM (
    SELECT team1_id AS team_id, team1_name AS team_name FROM raw.matches
    UNION ALL
    SELECT team2_id, team2_name FROM raw.matches
) t
GROUP BY team_id
HAVING COUNT(DISTINCT team_name) > 1;
-- 3 teams have more than one name:
-- 6248 The MongolZ | MongolZ
-- 6667 FaZe | FAZE | Faze Clan
-- 8474 100 Thieves | 100 thieves | 100Thieves
-- -> MA-02

-- check the names in event_teams
SELECT DISTINCT team_id, team_name
FROM raw.event_teams
WHERE team_id IN ('6248', '6667', '8474');
-- event_teams has one name per team: The MongolZ, FaZe, 100 Thieves
-- fix: take the team name from event_teams


-- 5. Winner
-- winner should be team1_name or team2_name
SELECT match_id, team1_name, team2_name, winner
FROM raw.matches
WHERE winner <> team1_name AND winner <> team2_name;
-- 7 rows. 6 have a wrong winner name: NAVI, NIP, Furia, Ninjas In Pyjamas, 100 thieves, 100Thieves -> MA-03
-- 1 row (2400613) has the right winner, the wrong name is in team1_name (MA-02)

-- winner should be the team with the higher score
SELECT match_id, team1_name, team2_name, team1_maps_won, team2_maps_won, winner
FROM raw.matches
WHERE (team1_maps_won::int > team2_maps_won::int AND winner = team2_name)
   OR (team2_maps_won::int > team1_maps_won::int AND winner = team1_name);
-- 3 rows: 2400777, 2400785, 2400789 -> MA-04

-- which one is wrong, the score or the winner? look at the maps in match_maps
SELECT match_id, team1_name, team1_score, team2_name, team2_score
FROM raw.match_maps
WHERE match_id IN ('2400777', '2400785', '2400789') AND played = 'yes'
ORDER BY match_id;
-- the maps agree with the score, so the winner column is wrong
-- fix: get the winner from the score

-- note: in Bo1 matches maps_won has the round score (like 13-6), not 1-0.
-- HLTV shows it like this, so it is not an error. The higher number is still the winner.


-- 6. Dates
-- date_unix_ms should have 13 digits (milliseconds)
SELECT LENGTH(date_unix_ms), COUNT(*)
FROM raw.matches
GROUP BY LENGTH(date_unix_ms);
-- 105 rows have 13 digits, 4 rows have 10 digits

SELECT match_id, date_unix_ms, date_text
FROM raw.matches
WHERE LENGTH(date_unix_ms) = 10;
-- 2400568, 2400614, 2400774, 2400781 are in seconds, not milliseconds -> MA-05
-- fix: multiply by 1000

-- all match days
SELECT date_text, COUNT(*)
FROM raw.matches
GROUP BY date_text
ORDER BY COUNT(*);
-- one match is on '28th of November 2025', all others are in 2026

SELECT match_id, date_text, event_name
FROM raw.matches
WHERE date_text LIKE '%2025%';
-- 2400596 -> MA-06
-- the tournament is in 2026 and the other matches of that round are on 28th of November 2026
-- fix: change the year to 2026


-- 7. Links to other tables
-- every match should have maps
SELECT m.match_id
FROM raw.matches m
LEFT JOIN raw.match_maps mm ON mm.match_id = m.match_id
WHERE mm.match_id IS NULL;
-- 0 rows

-- every map should belong to a match
SELECT DISTINCT mm.match_id
FROM raw.match_maps mm
LEFT JOIN raw.matches m ON m.match_id = mm.match_id
WHERE m.match_id IS NULL;
-- 0 rows
