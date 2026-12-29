-- Q1-Q5 use only rounds 1-24, overtime rounds have no equipment value.


-- Q1. How often does the team with the more expensive equipment win the round?
WITH rounds_with_teams AS (
    SELECT r.*, m.team1_id, m.team2_id
    FROM core.rounds r
    JOIN core.match_maps mm ON mm.mapstatsid = r.mapstatsid
    JOIN core.matches m ON m.match_id = mm.match_id
    WHERE r.round_number <= 24
      AND r.team1_equipment_value != r.team2_equipment_value
)
SELECT
    COUNT(*) AS rounds,
    SUM(CASE WHEN team1_equipment_value > team2_equipment_value AND winner_team_id = team1_id THEN 1
             WHEN team2_equipment_value > team1_equipment_value AND winner_team_id = team2_id THEN 1
             ELSE 0 END) AS richer_team_won,
    ROUND(100.0 * SUM(CASE WHEN team1_equipment_value > team2_equipment_value AND winner_team_id = team1_id THEN 1
                           WHEN team2_equipment_value > team1_equipment_value AND winner_team_id = team2_id THEN 1
                           ELSE 0 END) / COUNT(*), 1) AS pct
FROM rounds_with_teams;


-- Q2. Does a bigger money difference mean a higher chance to win?
WITH rounds_with_teams AS (
    SELECT r.*, m.team1_id, m.team2_id
    FROM core.rounds r
    JOIN core.match_maps mm ON mm.mapstatsid = r.mapstatsid
    JOIN core.matches m ON m.match_id = mm.match_id
    WHERE r.round_number <= 24
      AND r.team1_equipment_value != r.team2_equipment_value
),
grouped AS (
    SELECT
        CASE WHEN ABS(team1_equipment_value - team2_equipment_value) < 5000 THEN '1. 0-5k'
             WHEN ABS(team1_equipment_value - team2_equipment_value) < 10000 THEN '2. 5-10k'
             WHEN ABS(team1_equipment_value - team2_equipment_value) < 20000 THEN '3. 10-20k'
             ELSE '4. 20k+'
        END AS difference,
        CASE WHEN team1_equipment_value > team2_equipment_value AND winner_team_id = team1_id THEN 1
             WHEN team2_equipment_value > team1_equipment_value AND winner_team_id = team2_id THEN 1
             ELSE 0
        END AS richer_won
    FROM rounds_with_teams
)
SELECT difference, COUNT(*) AS rounds, ROUND(100.0 * SUM(richer_won) / COUNT(*), 1) AS richer_team_won_pct
FROM grouped
GROUP BY difference
ORDER BY difference;


-- Q3. What is the win rate for each buy type?
-- every round is looked at from both teams, so each round gives 2 rows
WITH rounds_with_teams AS (
    SELECT r.*, m.team1_id, m.team2_id
    FROM core.rounds r
    JOIN core.match_maps mm ON mm.mapstatsid = r.mapstatsid
    JOIN core.matches m ON m.match_id = mm.match_id
    WHERE r.round_number <= 24
),
team_rounds AS (
    SELECT team1_buy_type AS buy, team2_buy_type AS opponent_buy,
           CASE WHEN winner_team_id = team1_id THEN 1 ELSE 0 END AS won
    FROM rounds_with_teams
    UNION ALL
    SELECT team2_buy_type, team1_buy_type,
           CASE WHEN winner_team_id = team2_id THEN 1 ELSE 0 END
    FROM rounds_with_teams
)
SELECT buy, opponent_buy, COUNT(*) AS rounds, ROUND(100.0 * SUM(won) / COUNT(*), 1) AS win_pct
FROM team_rounds
WHERE buy != 'pistol round'
GROUP BY buy, opponent_buy
ORDER BY buy, opponent_buy;


-- Q4. How often do eco rounds win, and which teams won the most?
WITH rounds_with_teams AS (
    SELECT r.*, m.team1_id, m.team2_id
    FROM core.rounds r
    JOIN core.match_maps mm ON mm.mapstatsid = r.mapstatsid
    JOIN core.matches m ON m.match_id = mm.match_id
),
eco_rounds AS (
    SELECT team1_id AS team_id, CASE WHEN winner_team_id = team1_id THEN 1 ELSE 0 END AS won
    FROM rounds_with_teams
    WHERE team1_buy_type = 'eco' AND team2_buy_type = 'full buy'
    UNION ALL
    SELECT team2_id, CASE WHEN winner_team_id = team2_id THEN 1 ELSE 0 END
    FROM rounds_with_teams
    WHERE team2_buy_type = 'eco' AND team1_buy_type = 'full buy'
)
SELECT
    t.team_name,
    COUNT(*) AS eco_rounds,
    SUM(e.won) AS eco_wins,
    (SELECT SUM(won) FROM eco_rounds) AS eco_wins_all_teams,
    (SELECT COUNT(*) FROM eco_rounds) AS eco_rounds_all_teams
FROM eco_rounds e
JOIN core.teams t ON t.team_id = e.team_id
GROUP BY t.team_name
ORDER BY eco_wins DESC, eco_rounds
LIMIT 5;


-- Q5. Does the team that wins the pistol round also win the next rounds?
SELECT
    COUNT(*) AS pistol_rounds,
    SUM(CASE WHEN r2.winner_team_id = p.winner_team_id THEN 1 ELSE 0 END) AS won_next_round,
    SUM(CASE WHEN r2.winner_team_id = p.winner_team_id AND r3.winner_team_id = p.winner_team_id
             THEN 1 ELSE 0 END) AS won_next_two
FROM core.rounds p
JOIN core.rounds r2 ON r2.mapstatsid = p.mapstatsid AND r2.round_number = p.round_number + 1
JOIN core.rounds r3 ON r3.mapstatsid = p.mapstatsid AND r3.round_number = p.round_number + 2
WHERE p.round_number IN (1, 13);


-- Q6. Is there a difference between CT and T side?
-- ct_win, bomb_defused and stopwatch (time ran out) are CT wins
SELECT
    m.map_name,
    COUNT(*) AS rounds,
    ROUND(100.0 * SUM(CASE WHEN r.outcome IN ('ct_win', 'bomb_defused', 'stopwatch') THEN 1 ELSE 0 END)
          / COUNT(*), 1) AS ct_win_pct
FROM core.rounds r
JOIN core.match_maps mm ON mm.mapstatsid = r.mapstatsid
JOIN core.maps m ON m.map_id = mm.map_id
GROUP BY m.map_name
ORDER BY ct_win_pct DESC;


-- Q7. Who were the best players? (at least 5 maps)
SELECT
    p.nickname,
    COUNT(*) AS maps,
    ROUND(AVG(s.rating), 2) AS avg_rating,
    ROUND(AVG(s.adr), 1) AS avg_adr,
    SUM(s.kills) AS kills,
    SUM(s.deaths) AS deaths
FROM core.player_map_stats s
JOIN core.players p ON p.player_id = s.player_id
WHERE s.side = 'Both'
GROUP BY p.nickname
HAVING COUNT(*) >= 5
ORDER BY AVG(s.rating) DESC
LIMIT 10;


-- Q8. What share of their matches did each team win?
WITH team_matches AS (
    SELECT team1_id AS team_id, CASE WHEN winner_team_id = team1_id THEN 1 ELSE 0 END AS won
    FROM core.matches
    UNION ALL
    SELECT team2_id, CASE WHEN winner_team_id = team2_id THEN 1 ELSE 0 END
    FROM core.matches
)
SELECT
    t.team_name,
    COUNT(*) AS matches,
    SUM(tm.won) AS wins,
    ROUND(100.0 * SUM(tm.won) / COUNT(*), 1) AS win_pct
FROM team_matches tm
JOIN core.teams t ON t.team_id = tm.team_id
GROUP BY t.team_name
ORDER BY win_pct DESC, matches DESC;


-- Q9. Which maps were picked and banned the most?
SELECT
    m.map_name,
    SUM(CASE WHEN v.action = 'picked' THEN 1 ELSE 0 END) AS picked,
    SUM(CASE WHEN v.action = 'removed' THEN 1 ELSE 0 END) AS banned,
    SUM(CASE WHEN v.action = 'left over' THEN 1 ELSE 0 END) AS left_over
FROM core.vetoes v
JOIN core.maps m ON m.map_id = v.map_id
GROUP BY m.map_name
ORDER BY picked DESC;


-- Q10. How much prize money did each team win?
SELECT t.team_name, SUM(e.prize_money) AS prize_money
FROM core.event_teams e
JOIN core.teams t ON t.team_id = e.team_id
GROUP BY t.team_name
HAVING SUM(e.prize_money) > 0
ORDER BY prize_money DESC;
