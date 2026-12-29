# Data Profiling Report

Before cleaning the data I checked the raw tables for problems.
I looked for missing values, duplicates, wrong formats and values that don't make sense.
The queries are in `profiling/scripts/`. The fixes will be done in the staging step.

I checked two tables in detail: `players` and `matches`. For the other tables I did simpler checks (see the end of this report).

## Summary

| ID | Table | Problem | Rows | Fix |
|----|-------|---------|------|-----|
| PL-01 | players | same player 2 times, nickname written differently | 3 | keep the row with the right nickname |
| PL-02 | players | country is empty | 4 | take country from event_teams |
| PL-03 | players | age without "years" | 6 | make age a number |
| PL-04 | players | birth_date in different formats | 10 | convert to date |
| PL-05 | players | players missing from the table | 3 | add them from event_teams |
| PL-06 | players | fake real names ('-', 'unknown') | 3 | change to NULL |
| MA-01 | matches | duplicate rows | 2 | keep one |
| MA-02 | matches | team names written differently | 6 | take the name from event_teams |
| MA-03 | matches | winner name written differently | 6 | get the winner from the score |
| MA-04 | matches | winner doesn't match the score | 3 | get the winner from the score |
| MA-05 | matches | date_unix_ms in seconds, not milliseconds | 4 | multiply by 1000 |
| MA-06 | matches | match date in 2025 instead of 2026 | 1 | change the year |

---

## players

160 rows, 157 different player ids.

**PL-01: Same player 2 times**
Players 12732, 22922 and 24457 are in the table twice. Both rows are the same, only the nickname is written differently (FL1T / fl1t, EmiliaQAQ / emiliaqaq, xelex / XELEX).
In `player_map_stats` the names are always written FL1T, EmiliaQAQ and xelex, so these are the right ones.
Fix: keep only the row with that nickname.

**PL-02: Empty country**
4 players have no country. `event_teams` has the country for all of them (3 Russia, 1 Sweden).
Fix: take the country from `event_teams`.

**PL-03: Age format**
Most ages look like "22 years", but 6 are only the number ("19").
Fix: remove " years" and store age as a number.

**PL-04: Birth date format**
Most dates look like "8 June 2004", but 5 look like "21.04.2002" and 5 like "2000-06-15".
Fix: convert all three formats to a real date.

**PL-05: Missing players**
apEX, XANTARES and TeSeS have stats in `player_map_stats` and are in `event_teams`, but they are not in `players`. Without them, the stats would point to players that don't exist.
Fix: add them from `event_teams` (id, nickname, country). The other columns stay empty.

**PL-06: Fake real names**
3 players have '-' or 'unknown' as real name. These are not real names, they mean "we don't know".
Fix: change them to NULL.

**Other things I noticed (not errors)**
- 2 players have no current team. They didn't have a team when the data was collected, so this is fine.
- 1 player has no birth date. It is also missing on HLTV, so I keep it empty.

---

## matches

109 rows, 107 different match ids.

**MA-01: Duplicate rows**
Matches 2400605 and 2400790 are in the table twice, with exactly the same values.
Fix: keep one row.

**MA-02: Team names**
Some teams have different names for the same team id: "MongolZ" instead of "The MongolZ", "FAZE" and "Faze Clan" instead of "FaZe", "100 thieves" and "100Thieves" instead of "100 Thieves". `event_teams` has only one name per team.
Fix: take the team name from `event_teams`.

**MA-03: Winner name**
In 6 matches the winner is not written like the team name, for example "NAVI" instead of "Natus Vincere" or "NIP" instead of "Ninjas in Pyjamas".
Fix: don't use the winner text, get the winner from the score.

**MA-04: Winner doesn't match the score**
In 3 matches (2400777, 2400785, 2400789) the winner is the team that lost. I checked the maps in `match_maps` and they agree with the score, so the winner column is wrong.
Fix: get the winner from the score.

**MA-05: Timestamp in seconds**
`date_unix_ms` should be in milliseconds (13 digits), but 4 matches have 10 digits (seconds).
Fix: multiply these by 1000.

**MA-06: Wrong year**
Match 2400596 is dated 28 November 2025. The tournament was in 2026, and the other matches from the same round are on 28 November 2026.
Fix: change the year to 2026.

**Other things I noticed (not errors)**
- In Bo1 matches, `team1_maps_won` / `team2_maps_won` show the round score (like 13-6), not 1-0. HLTV shows it like this. The higher number is still the winner.
- The ranks look like "#5", so I need to remove the "#" to make them numbers.
- All matches have maps in `match_maps`, and all maps belong to a match.

---

## Other tables

Script: `03_profile_other_tables.sql`

For `match_maps`, `vetoes`, `player_map_stats`, `rounds`, `event_teams` and `prizes` I checked the row count, duplicates, missing values and the links to other tables. I didn't find errors, but there are some things to remember for staging:

| Table | Rows | Note |
|-------|------|------|
| match_maps | 243 | 35 maps were not played. Their score is '-', which becomes NULL. |
| vetoes | 749 | The 'left over' map has no team, because nobody picks it. |
| player_map_stats | 6240 | Every player has 3 rows per map (Both, CT, T). For totals I use only 'Both'. Some columns have 2 values, like kills_hs '17 (11)', so I split them. kast has a % sign. A few CT/T rows have '-' in kast or adr, these become NULL. |
| rounds | 4511 | 148 overtime rounds have no equipment value. HLTV doesn't show it for overtime. |
| event_teams | 240 | 16 teams and 80 players in each stage. |
| prizes | 48 | Teams that go to the next stage get no prize money in that stage, so the value is empty. |

Other checks that were fine:
- no duplicate rows in any table
- every played map has 10 players and the right number of rounds (13-10 = 23 rounds)
- vetoes, stats and rounds all belong to an existing match or map
