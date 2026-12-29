TRUNCATE staging.players;

INSERT INTO staging.players
SELECT DISTINCT
    p.player_id::int,
    COALESCE(s.player_name, p.nickname),                                    -- PL-01
    CASE WHEN p.real_name IN ('-', 'unknown') THEN NULL ELSE p.real_name END, -- PL-06
    COALESCE(p.country, e.player_country),                                  -- PL-02
    REPLACE(p.age, ' years', '')::int,                                      -- PL-03
    CASE                                                                    -- PL-04
        WHEN p.birth_date LIKE '%.%' THEN to_date(p.birth_date, 'DD.MM.YYYY')
        WHEN p.birth_date LIKE '%-%' THEN to_date(p.birth_date, 'YYYY-MM-DD')
        ELSE to_date(p.birth_date, 'DD Month YYYY')
    END,
    p.current_team,
    p.profile_url
FROM raw.players p
LEFT JOIN (SELECT DISTINCT player_id, player_name FROM raw.player_map_stats) s ON s.player_id = p.player_id
LEFT JOIN (SELECT DISTINCT player_id, player_country FROM raw.event_teams) e ON e.player_id = p.player_id;

-- PL-05
INSERT INTO staging.players (player_id, nickname, country)
SELECT DISTINCT player_id::int, player_nickname, player_country
FROM raw.event_teams
WHERE player_id NOT IN (SELECT player_id FROM raw.players);


TRUNCATE staging.matches;

-- MA-01: DISTINCT
INSERT INTO staging.matches
SELECT DISTINCT
    m.match_id::int,
    m.event_id::int,
    m.event_name,
    m.match_url,
    to_timestamp(                                                           -- MA-05
        CASE WHEN LENGTH(m.date_unix_ms) = 10 THEN m.date_unix_ms::bigint * 1000
             ELSE m.date_unix_ms::bigint
        END / 1000.0
    ) AT TIME ZONE 'UTC',
    split_part(m.format_description, ' ', 3)::int,
    split_part(m.format_description, ' * ', 2),
    m.team1_id::int,
    t1.team_name,                                                           -- MA-02
    m.team1_country,
    REPLACE(m.team1_hltv_rank, '#', '')::int,
    REPLACE(m.team1_vrs_rank, '#', '')::int,
    m.team2_id::int,
    t2.team_name,
    m.team2_country,
    REPLACE(m.team2_hltv_rank, '#', '')::int,
    REPLACE(m.team2_vrs_rank, '#', '')::int,
    -- bo1 has the round score (13-6) instead of 1-0
    CASE WHEN split_part(m.format_description, ' ', 3) = '1'
         THEN CASE WHEN m.team1_maps_won::int > m.team2_maps_won::int THEN 1 ELSE 0 END
         ELSE m.team1_maps_won::int
    END,
    CASE WHEN split_part(m.format_description, ' ', 3) = '1'
         THEN CASE WHEN m.team2_maps_won::int > m.team1_maps_won::int THEN 1 ELSE 0 END
         ELSE m.team2_maps_won::int
    END,
    CASE WHEN m.team1_maps_won::int > m.team2_maps_won::int THEN m.team1_id::int  -- MA-03, MA-04
         ELSE m.team2_id::int
    END
FROM raw.matches m
JOIN (SELECT DISTINCT team_id, team_name FROM raw.event_teams) t1 ON t1.team_id = m.team1_id
JOIN (SELECT DISTINCT team_id, team_name FROM raw.event_teams) t2 ON t2.team_id = m.team2_id;

-- MA-06
UPDATE staging.matches
SET match_time = match_time + INTERVAL '1 year'
WHERE EXTRACT(YEAR FROM match_time) = 2025;


TRUNCATE staging.match_maps;

INSERT INTO staging.match_maps
SELECT
    match_id::int,
    mapstatsid::int,
    map_number::int,
    map_name,
    team1_name,
    NULLIF(team1_score, '-')::int,
    team2_name,
    NULLIF(team2_score, '-')::int,
    team1_starting_side,
    team1_first_half::int,
    team2_first_half::int,
    team1_second_half::int,
    team2_second_half::int,
    team1_overtime::int,
    team2_overtime::int,
    picked_by,
    played = 'yes'
FROM raw.match_maps;


TRUNCATE staging.vetoes;

INSERT INTO staging.vetoes
SELECT match_id::int, step::int, team_name, action, map_name
FROM raw.vetoes;


TRUNCATE staging.player_map_stats;

INSERT INTO staging.player_map_stats
SELECT
    match_id::int,
    mapstatsid::int,
    map_name,
    side,
    team_name,
    opponent_name,
    player_id::int,
    player_name,
    split_part(kills_hs, ' ', 1)::int,
    REPLACE(REPLACE(split_part(kills_hs, ' ', 2), '(', ''), ')', '')::int,
    split_part(assists_flash, ' ', 1)::int,
    REPLACE(REPLACE(split_part(assists_flash, ' ', 2), '(', ''), ')', '')::int,
    split_part(deaths_traded, ' ', 1)::int,
    REPLACE(REPLACE(split_part(deaths_traded, ' ', 2), '(', ''), ')', '')::int,
    split_part(opening_kills_deaths, ' : ', 1)::int,
    split_part(opening_kills_deaths, ' : ', 2)::int,
    multi_kill_rounds::int,
    REPLACE(NULLIF(kast, '-'), '%', '')::numeric,
    clutches_won::int,
    NULLIF(adr, '-')::numeric,
    REPLACE(REPLACE(round_swing, '%', ''), '+', '')::numeric,
    rating_3_0::numeric
FROM raw.player_map_stats;


TRUNCATE staging.rounds;

INSERT INTO staging.rounds
SELECT
    match_id::int,
    mapstatsid::int,
    map_name,
    round_number::int,
    winner_team,
    outcome,
    team1_name,
    team1_equipment_value::int,
    team1_buy_icon,
    team2_name,
    team2_equipment_value::int,
    team2_buy_icon
FROM raw.rounds;


TRUNCATE staging.event_teams;

INSERT INTO staging.event_teams
SELECT
    event_id::int,
    event_name,
    team_id::int,
    team_name,
    REPLACE(hltv_rank_at_event_start, '#', '')::int,
    REPLACE(vrs_rank_at_event_start, '#', '')::int,
    qualified_via,
    player_id::int,
    player_nickname,
    player_country,
    coach
FROM raw.event_teams;


TRUNCATE staging.prizes;

INSERT INTO staging.prizes
SELECT
    event_id::int,
    event_name,
    team_id::int,
    team_name,
    placement,
    REPLACE(REPLACE(prize_money, '$', ''), ',', '')::int,
    next_stage
FROM raw.prizes;


SELECT 'players', COUNT(*) FROM staging.players
UNION ALL SELECT 'matches', COUNT(*) FROM staging.matches
UNION ALL SELECT 'match_maps', COUNT(*) FROM staging.match_maps
UNION ALL SELECT 'vetoes', COUNT(*) FROM staging.vetoes
UNION ALL SELECT 'player_map_stats', COUNT(*) FROM staging.player_map_stats
UNION ALL SELECT 'rounds', COUNT(*) FROM staging.rounds
UNION ALL SELECT 'event_teams', COUNT(*) FROM staging.event_teams
UNION ALL SELECT 'prizes', COUNT(*) FROM staging.prizes;
