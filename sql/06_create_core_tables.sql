DROP TABLE IF EXISTS core.rounds;
DROP TABLE IF EXISTS core.player_map_stats;
DROP TABLE IF EXISTS core.vetoes;
DROP TABLE IF EXISTS core.match_maps;
DROP TABLE IF EXISTS core.matches;
DROP TABLE IF EXISTS core.event_players;
DROP TABLE IF EXISTS core.event_teams;
DROP TABLE IF EXISTS core.maps;
DROP TABLE IF EXISTS core.players;
DROP TABLE IF EXISTS core.teams;
DROP TABLE IF EXISTS core.events;


CREATE TABLE core.events (
    event_id    INTEGER PRIMARY KEY,
    event_name  TEXT NOT NULL
);

CREATE TABLE core.teams (
    team_id    INTEGER PRIMARY KEY,
    team_name  TEXT NOT NULL,
    country    TEXT
);

CREATE TABLE core.players (
    player_id     INTEGER PRIMARY KEY,
    nickname      TEXT NOT NULL,
    real_name     TEXT,
    country       TEXT,
    age           INTEGER,
    birth_date    DATE,
    current_team  TEXT,
    profile_url   TEXT
);

CREATE TABLE core.maps (
    map_id    SERIAL PRIMARY KEY,
    map_name  TEXT NOT NULL UNIQUE
);


CREATE TABLE core.event_teams (
    event_id       INTEGER REFERENCES core.events (event_id),
    team_id        INTEGER REFERENCES core.teams (team_id),
    hltv_rank      INTEGER,
    vrs_rank       INTEGER,
    qualified_via  TEXT,
    coach          TEXT,
    placement      TEXT,
    prize_money    INTEGER,
    next_stage     TEXT,
    PRIMARY KEY (event_id, team_id)
);

CREATE TABLE core.event_players (
    event_id   INTEGER,
    player_id  INTEGER REFERENCES core.players (player_id),
    team_id    INTEGER,
    PRIMARY KEY (event_id, player_id),
    FOREIGN KEY (event_id, team_id) REFERENCES core.event_teams (event_id, team_id)
);


CREATE TABLE core.matches (
    match_id         INTEGER PRIMARY KEY,
    event_id         INTEGER NOT NULL REFERENCES core.events (event_id),
    match_time       TIMESTAMP,
    best_of          INTEGER CHECK (best_of IN (1, 3, 5)),
    stage_round      TEXT,
    team1_id         INTEGER NOT NULL REFERENCES core.teams (team_id),
    team2_id         INTEGER NOT NULL REFERENCES core.teams (team_id),
    team1_hltv_rank  INTEGER,
    team1_vrs_rank   INTEGER,
    team2_hltv_rank  INTEGER,
    team2_vrs_rank   INTEGER,
    team1_maps_won   INTEGER,
    team2_maps_won   INTEGER,
    winner_team_id   INTEGER REFERENCES core.teams (team_id),
    CHECK (team1_id != team2_id),
    CHECK (winner_team_id IN (team1_id, team2_id))
);

CREATE TABLE core.match_maps (
    match_id             INTEGER REFERENCES core.matches (match_id),
    map_number           INTEGER,
    mapstatsid           INTEGER UNIQUE,
    map_id               INTEGER NOT NULL REFERENCES core.maps (map_id),
    picked_by_team_id    INTEGER REFERENCES core.teams (team_id),
    played               BOOLEAN NOT NULL,
    team1_score          INTEGER,
    team2_score          INTEGER,
    team1_starting_side  TEXT,
    team1_first_half     INTEGER,
    team2_first_half     INTEGER,
    team1_second_half    INTEGER,
    team2_second_half    INTEGER,
    team1_overtime       INTEGER,
    team2_overtime       INTEGER,
    PRIMARY KEY (match_id, map_number)
);

CREATE TABLE core.vetoes (
    match_id  INTEGER REFERENCES core.matches (match_id),
    step      INTEGER,
    team_id   INTEGER REFERENCES core.teams (team_id),
    action    TEXT NOT NULL CHECK (action IN ('removed', 'picked', 'left over')),
    map_id    INTEGER NOT NULL REFERENCES core.maps (map_id),
    PRIMARY KEY (match_id, step)
);


CREATE TABLE core.player_map_stats (
    mapstatsid         INTEGER REFERENCES core.match_maps (mapstatsid),
    player_id          INTEGER REFERENCES core.players (player_id),
    side               TEXT CHECK (side IN ('Both', 'CT', 'T')),
    team_id            INTEGER NOT NULL REFERENCES core.teams (team_id),
    kills              INTEGER,
    headshots          INTEGER,
    assists            INTEGER,
    flash_assists      INTEGER,
    deaths             INTEGER,
    traded_deaths      INTEGER,
    opening_kills      INTEGER,
    opening_deaths     INTEGER,
    multi_kill_rounds  INTEGER,
    kast_pct           NUMERIC(5,1),
    clutches_won       INTEGER,
    adr                NUMERIC(5,1),
    round_swing_pct    NUMERIC(5,2),
    rating             NUMERIC(4,2),
    PRIMARY KEY (mapstatsid, player_id, side)
);

CREATE TABLE core.rounds (
    mapstatsid             INTEGER REFERENCES core.match_maps (mapstatsid),
    round_number           INTEGER,
    winner_team_id         INTEGER NOT NULL REFERENCES core.teams (team_id),
    outcome                TEXT,
    team1_side             TEXT CHECK (team1_side IN ('CT', 'T')),
    team1_buy_type         TEXT CHECK (team1_buy_type IN ('pistol round', 'eco', 'force buy', 'full buy')),
    team1_equipment_value  INTEGER,
    team2_side             TEXT CHECK (team2_side IN ('CT', 'T')),
    team2_buy_type         TEXT CHECK (team2_buy_type IN ('pistol round', 'eco', 'force buy', 'full buy')),
    team2_equipment_value  INTEGER,
    PRIMARY KEY (mapstatsid, round_number)
);
