DROP TABLE IF EXISTS staging.players;
CREATE TABLE staging.players (
    player_id     INTEGER,
    nickname      TEXT,
    real_name     TEXT,
    country       TEXT,
    age           INTEGER,
    birth_date    DATE,
    current_team  TEXT,
    profile_url   TEXT
);


DROP TABLE IF EXISTS staging.matches;
CREATE TABLE staging.matches (
    match_id          INTEGER,
    event_id          INTEGER,
    event_name        TEXT,
    match_url         TEXT,
    match_time        TIMESTAMP,
    best_of           INTEGER,
    stage_round       TEXT,
    team1_id          INTEGER,
    team1_name        TEXT,
    team1_country     TEXT,
    team1_hltv_rank   INTEGER,
    team1_vrs_rank    INTEGER,
    team2_id          INTEGER,
    team2_name        TEXT,
    team2_country     TEXT,
    team2_hltv_rank   INTEGER,
    team2_vrs_rank    INTEGER,
    team1_maps_won    INTEGER,
    team2_maps_won    INTEGER,
    winner_team_id    INTEGER
);


DROP TABLE IF EXISTS staging.match_maps;
CREATE TABLE staging.match_maps (
    match_id             INTEGER,
    mapstatsid           INTEGER,
    map_number           INTEGER,
    map_name             TEXT,
    team1_name           TEXT,
    team1_score          INTEGER,
    team2_name           TEXT,
    team2_score          INTEGER,
    team1_starting_side  TEXT,
    team1_first_half     INTEGER,
    team2_first_half     INTEGER,
    team1_second_half    INTEGER,
    team2_second_half    INTEGER,
    team1_overtime       INTEGER,
    team2_overtime       INTEGER,
    picked_by            TEXT,
    played               BOOLEAN
);


DROP TABLE IF EXISTS staging.vetoes;
CREATE TABLE staging.vetoes (
    match_id   INTEGER,
    step       INTEGER,
    team_name  TEXT,
    action     TEXT,
    map_name   TEXT
);


DROP TABLE IF EXISTS staging.player_map_stats;
CREATE TABLE staging.player_map_stats (
    match_id               INTEGER,
    mapstatsid             INTEGER,
    map_name               TEXT,
    side                   TEXT,
    team_name              TEXT,
    opponent_name          TEXT,
    player_id              INTEGER,
    player_name            TEXT,
    kills                  INTEGER,
    headshots              INTEGER,
    assists                INTEGER,
    flash_assists          INTEGER,
    deaths                 INTEGER,
    traded_deaths          INTEGER,
    opening_kills          INTEGER,
    opening_deaths         INTEGER,
    multi_kill_rounds      INTEGER,
    kast_pct               NUMERIC(5,1),
    clutches_won           INTEGER,
    adr                    NUMERIC(5,1),
    round_swing_pct        NUMERIC(5,2),
    rating                 NUMERIC(4,2)
);


DROP TABLE IF EXISTS staging.rounds;
CREATE TABLE staging.rounds (
    match_id               INTEGER,
    mapstatsid             INTEGER,
    map_name               TEXT,
    round_number           INTEGER,
    winner_team            TEXT,
    outcome                TEXT,
    team1_name             TEXT,
    team1_equipment_value  INTEGER,
    team1_buy_icon         TEXT,
    team2_name             TEXT,
    team2_equipment_value  INTEGER,
    team2_buy_icon         TEXT
);


DROP TABLE IF EXISTS staging.event_teams;
CREATE TABLE staging.event_teams (
    event_id         INTEGER,
    event_name       TEXT,
    team_id          INTEGER,
    team_name        TEXT,
    hltv_rank        INTEGER,
    vrs_rank         INTEGER,
    qualified_via    TEXT,
    player_id        INTEGER,
    player_nickname  TEXT,
    player_country   TEXT,
    coach            TEXT
);


DROP TABLE IF EXISTS staging.prizes;
CREATE TABLE staging.prizes (
    event_id     INTEGER,
    event_name   TEXT,
    team_id      INTEGER,
    team_name    TEXT,
    placement    TEXT,
    prize_money  INTEGER,
    next_stage   TEXT
);
