TRUNCATE core.events, core.teams, core.players, core.maps, core.event_teams,
         core.event_players, core.matches, core.match_maps, core.vetoes,
         core.player_map_stats, core.rounds;


INSERT INTO core.events
SELECT DISTINCT event_id, event_name
FROM staging.event_teams;


-- country is only in matches
WITH countries AS (
    SELECT team1_id AS team_id, team1_country AS country FROM staging.matches
    UNION
    SELECT team2_id, team2_country FROM staging.matches
)
INSERT INTO core.teams
SELECT DISTINCT e.team_id, e.team_name, c.country
FROM staging.event_teams e
LEFT JOIN countries c ON c.team_id = e.team_id;


INSERT INTO core.players
SELECT * FROM staging.players;


INSERT INTO core.maps (map_name)
SELECT DISTINCT map_name
FROM staging.vetoes
ORDER BY map_name;


INSERT INTO core.event_teams
SELECT DISTINCT e.event_id, e.team_id, e.hltv_rank, e.vrs_rank, e.qualified_via, e.coach,
       p.placement, p.prize_money, p.next_stage
FROM staging.event_teams e
LEFT JOIN staging.prizes p ON p.event_id = e.event_id AND p.team_id = e.team_id;


INSERT INTO core.event_players
SELECT event_id, player_id, team_id
FROM staging.event_teams;


INSERT INTO core.matches
SELECT match_id, event_id, match_time, best_of, stage_round, team1_id, team2_id,
       team1_hltv_rank, team1_vrs_rank, team2_hltv_rank, team2_vrs_rank,
       team1_maps_won, team2_maps_won, winner_team_id
FROM staging.matches;


-- 'decider' has no team, so picked_by_team_id is null
INSERT INTO core.match_maps
SELECT mm.match_id, mm.map_number, mm.mapstatsid, m.map_id, t.team_id, mm.played,
       mm.team1_score, mm.team2_score, mm.team1_starting_side,
       mm.team1_first_half, mm.team2_first_half, mm.team1_second_half, mm.team2_second_half,
       mm.team1_overtime, mm.team2_overtime
FROM staging.match_maps mm
JOIN core.maps m ON m.map_name = mm.map_name
LEFT JOIN core.teams t ON t.team_name = mm.picked_by;


INSERT INTO core.vetoes
SELECT v.match_id, v.step, t.team_id, v.action, m.map_id
FROM staging.vetoes v
JOIN core.maps m ON m.map_name = v.map_name
LEFT JOIN core.teams t ON t.team_name = v.team_name;


INSERT INTO core.player_map_stats
SELECT s.mapstatsid, s.player_id, s.side, t.team_id, s.kills, s.headshots, s.assists,
       s.flash_assists, s.deaths, s.traded_deaths, s.opening_kills, s.opening_deaths,
       s.multi_kill_rounds, s.kast_pct, s.clutches_won, s.adr, s.round_swing_pct, s.rating
FROM staging.player_map_stats s
JOIN core.teams t ON t.team_name = s.team_name;


-- buy icon looks like 'ctRifleArmorWin', overtime rounds have no icon
INSERT INTO core.rounds
SELECT r.mapstatsid, r.round_number, w.team_id, r.outcome,
       CASE WHEN r.team1_buy_icon LIKE 'ct%' THEN 'CT'
            WHEN r.team1_buy_icon LIKE 't%' THEN 'T'
       END,
       CASE WHEN r.team1_buy_icon IS NULL OR r.team1_buy_icon = '' THEN NULL
            WHEN r.round_number IN (1, 13) THEN 'pistol round'
            WHEN r.team1_buy_icon LIKE '%Pistol%' THEN 'eco'
            WHEN r.team1_buy_icon LIKE '%Forcebuy%' THEN 'force buy'
            ELSE 'full buy'
       END,
       r.team1_equipment_value,
       CASE WHEN r.team2_buy_icon LIKE 'ct%' THEN 'CT'
            WHEN r.team2_buy_icon LIKE 't%' THEN 'T'
       END,
       CASE WHEN r.team2_buy_icon IS NULL OR r.team2_buy_icon = '' THEN NULL
            WHEN r.round_number IN (1, 13) THEN 'pistol round'
            WHEN r.team2_buy_icon LIKE '%Pistol%' THEN 'eco'
            WHEN r.team2_buy_icon LIKE '%Forcebuy%' THEN 'force buy'
            ELSE 'full buy'
       END,
       r.team2_equipment_value
FROM staging.rounds r
JOIN core.teams w ON w.team_name = r.winner_team;


SELECT 'events', COUNT(*) FROM core.events
UNION ALL SELECT 'teams', COUNT(*) FROM core.teams
UNION ALL SELECT 'players', COUNT(*) FROM core.players
UNION ALL SELECT 'maps', COUNT(*) FROM core.maps
UNION ALL SELECT 'event_teams', COUNT(*) FROM core.event_teams
UNION ALL SELECT 'event_players', COUNT(*) FROM core.event_players
UNION ALL SELECT 'matches', COUNT(*) FROM core.matches
UNION ALL SELECT 'match_maps', COUNT(*) FROM core.match_maps
UNION ALL SELECT 'vetoes', COUNT(*) FROM core.vetoes
UNION ALL SELECT 'player_map_stats', COUNT(*) FROM core.player_map_stats
UNION ALL SELECT 'rounds', COUNT(*) FROM core.rounds;
