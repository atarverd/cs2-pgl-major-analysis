-- Profiling the other tables: match_maps, vetoes, player_map_stats, rounds, event_teams, prizes
-- Simple checks: row count, duplicates, missing values, links to other tables
-- No errors found, only some things to remember for staging


-- 1. match_maps
SELECT COUNT(*) FROM raw.match_maps;
-- 243 rows

-- one row per map of a match
SELECT match_id, map_number, COUNT(*)
FROM raw.match_maps
GROUP BY match_id, map_number
HAVING COUNT(*) > 1;
-- 0 rows

SELECT played, COUNT(*), COUNT(mapstatsid)
FROM raw.match_maps
GROUP BY played;
-- 208 played maps, all have a mapstatsid
-- 35 maps were not played (match ended earlier), they have no mapstatsid and the score is '-'
-- note: in staging the '-' scores become NULL


-- 2. vetoes
SELECT COUNT(*) FROM raw.vetoes;
-- 749 rows

SELECT match_id, step, COUNT(*)
FROM raw.vetoes
GROUP BY match_id, step
HAVING COUNT(*) > 1;
-- 0 rows

SELECT action, COUNT(*), COUNT(team_name)
FROM raw.vetoes
GROUP BY action;
-- removed 506, picked 136, left over 107
-- 'left over' rows have no team, because nobody chooses the last map. This is fine.


-- 3. player_map_stats
SELECT COUNT(*) FROM raw.player_map_stats;
-- 6240 rows

SELECT mapstatsid, player_id, side, COUNT(*)
FROM raw.player_map_stats
GROUP BY mapstatsid, player_id, side
HAVING COUNT(*) > 1;
-- 0 rows

SELECT side, COUNT(*)
FROM raw.player_map_stats
GROUP BY side;
-- Both 2080, CT 2080, T 2080
-- note: every player has 3 rows per map (both sides, CT only, T only).
-- when I sum stats I have to use only side = 'Both', otherwise everything is counted 3 times

-- every played map should have 10 players
SELECT mapstatsid, COUNT(*)
FROM raw.player_map_stats
WHERE side = 'Both'
GROUP BY mapstatsid
HAVING COUNT(*) <> 10;
-- 0 rows

SELECT kills_hs, assists_flash, kast, adr, rating_3_0
FROM raw.player_map_stats
LIMIT 5;
-- note: some columns have 2 numbers in one, like kills_hs '17 (11)' = 17 kills, 11 headshots.
-- kast has a % sign. In staging I split them into separate number columns.


-- 4. rounds
SELECT COUNT(*) FROM raw.rounds;
-- 4511 rows

SELECT mapstatsid, round_number, COUNT(*)
FROM raw.rounds
GROUP BY mapstatsid, round_number
HAVING COUNT(*) > 1;
-- 0 rows

-- number of rounds should be the same as the map score (13-10 = 23 rounds)
SELECT mm.mapstatsid, mm.team1_score, mm.team2_score, COUNT(*) AS rounds
FROM raw.match_maps mm
JOIN raw.rounds r ON r.mapstatsid = mm.mapstatsid
GROUP BY mm.mapstatsid, mm.team1_score, mm.team2_score
HAVING COUNT(*) <> mm.team1_score::int + mm.team2_score::int;
-- 0 rows

SELECT COUNT(*) FROM raw.rounds WHERE team1_equipment_value IS NULL;
SELECT COUNT(*) FROM raw.rounds WHERE team1_equipment_value IS NULL AND round_number::int > 24;
-- 148 rounds have no equipment value, all of them are overtime rounds (after round 24).
-- HLTV doesn't show economy for overtime, so this is fine.


-- 5. event_teams
SELECT COUNT(*) FROM raw.event_teams;
-- 240 rows

SELECT event_id, player_id, COUNT(*)
FROM raw.event_teams
GROUP BY event_id, player_id
HAVING COUNT(*) > 1;
-- 0 rows

SELECT event_id, COUNT(DISTINCT team_id), COUNT(*)
FROM raw.event_teams
GROUP BY event_id;
-- every stage has 16 teams and 80 players (5 per team)


-- 6. prizes
SELECT COUNT(*) FROM raw.prizes;
-- 48 rows

SELECT event_id, team_id, COUNT(*)
FROM raw.prizes
GROUP BY event_id, team_id
HAVING COUNT(*) > 1;
-- 0 rows

SELECT event_id, COUNT(*), COUNT(prize_money)
FROM raw.prizes
GROUP BY event_id;
-- 9303 Stage 1: 16 teams, no prize money
-- 9304 Stage 2: 16 teams, 8 with prize money
-- 8302 Stage 3: 16 teams, all with prize money
-- teams that go to the next stage get no money in that stage. This is fine.


-- 7. Links between tables
SELECT COUNT(*)
FROM raw.vetoes v
LEFT JOIN raw.matches m ON m.match_id = v.match_id
WHERE m.match_id IS NULL;
-- 0

SELECT COUNT(*)
FROM raw.player_map_stats s
LEFT JOIN raw.match_maps mm ON mm.mapstatsid = s.mapstatsid
WHERE mm.mapstatsid IS NULL;
-- 0

SELECT COUNT(*)
FROM raw.rounds r
LEFT JOIN raw.match_maps mm ON mm.mapstatsid = r.mapstatsid
WHERE mm.mapstatsid IS NULL;
-- 0
