-- 02_create_raw_tables.sql
-- Raw layer: one table per CSV, columns exactly as in the file.
-- Everything is TEXT on purpose: the import must never fail on bad values,
-- so problems stay visible for the data quality investigation.
-- Run while connected to the pgl_major_2026 database.

DROP TABLE IF EXISTS raw.matches;
CREATE TABLE raw.matches (
    match_id                   TEXT,
    event_id                   TEXT,
    event_name                 TEXT,
    match_url                  TEXT,
    date_unix_ms               TEXT,
    date_text                  TEXT,
    time_text                  TEXT,
    format_description         TEXT,
    team1_id                   TEXT,
    team1_name                 TEXT,
    team1_country              TEXT,
    team1_hltv_rank            TEXT,
    team1_vrs_rank             TEXT,
    team2_id                   TEXT,
    team2_name                 TEXT,
    team2_country              TEXT,
    team2_hltv_rank            TEXT,
    team2_vrs_rank             TEXT,
    team1_maps_won             TEXT,
    team2_maps_won             TEXT,
    winner                     TEXT
);

DROP TABLE IF EXISTS raw.match_maps;
CREATE TABLE raw.match_maps (
    match_id                   TEXT,
    mapstatsid                 TEXT,
    map_number                 TEXT,
    map_name                   TEXT,
    team1_name                 TEXT,
    team1_score                TEXT,
    team2_name                 TEXT,
    team2_score                TEXT,
    team1_starting_side        TEXT,
    team1_first_half           TEXT,
    team2_first_half           TEXT,
    team1_second_half          TEXT,
    team2_second_half          TEXT,
    team1_overtime             TEXT,
    team2_overtime             TEXT,
    half_score_text            TEXT,
    picked_by                  TEXT,
    played                     TEXT,
    stats_url                  TEXT,
    team_rating_text           TEXT,
    first_kills_text           TEXT,
    clutches_won_text          TEXT
);

DROP TABLE IF EXISTS raw.vetoes;
CREATE TABLE raw.vetoes (
    match_id                   TEXT,
    step                       TEXT,
    team_name                  TEXT,
    action                     TEXT,
    map_name                   TEXT,
    raw_text                   TEXT
);

DROP TABLE IF EXISTS raw.player_map_stats;
CREATE TABLE raw.player_map_stats (
    match_id                   TEXT,
    mapstatsid                 TEXT,
    map_name                   TEXT,
    side                       TEXT,
    team_name                  TEXT,
    opponent_name              TEXT,
    player_id                  TEXT,
    player_name                TEXT,
    kills_hs                   TEXT,
    assists_flash              TEXT,
    deaths_traded              TEXT,
    opening_kills_deaths       TEXT,
    multi_kill_rounds          TEXT,
    kast                       TEXT,
    clutches_won               TEXT,
    adr                        TEXT,
    round_swing                TEXT,
    rating_3_0                 TEXT
);

DROP TABLE IF EXISTS raw.rounds;
CREATE TABLE raw.rounds (
    match_id                   TEXT,
    mapstatsid                 TEXT,
    map_name                   TEXT,
    round_number               TEXT,
    winner_team                TEXT,
    outcome                    TEXT,
    score_after_round          TEXT,
    team1_name                 TEXT,
    team1_equipment_value      TEXT,
    team1_buy_icon             TEXT,
    team2_name                 TEXT,
    team2_equipment_value      TEXT,
    team2_buy_icon             TEXT
);

DROP TABLE IF EXISTS raw.event_teams;
CREATE TABLE raw.event_teams (
    event_id                   TEXT,
    event_name                 TEXT,
    team_id                    TEXT,
    team_name                  TEXT,
    hltv_rank_at_event_start   TEXT,
    vrs_rank_at_event_start    TEXT,
    qualified_via              TEXT,
    player_id                  TEXT,
    player_nickname            TEXT,
    player_country             TEXT,
    coach                      TEXT
);

DROP TABLE IF EXISTS raw.prizes;
CREATE TABLE raw.prizes (
    event_id                   TEXT,
    event_name                 TEXT,
    team_id                    TEXT,
    team_name                  TEXT,
    placement                  TEXT,
    prize_money                TEXT,
    next_stage                 TEXT
);

DROP TABLE IF EXISTS raw.players;
CREATE TABLE raw.players (
    player_id                  TEXT,
    nickname                   TEXT,
    real_name                  TEXT,
    country                    TEXT,
    age                        TEXT,
    birth_date                 TEXT,
    current_team               TEXT,
    profile_url                TEXT
);

