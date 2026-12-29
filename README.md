# CS2 PGL Major Singapore 2026 analysis

A SQL project on match data from the CS2 PGL Major Singapore 2026 (all 3 stages, 107 matches, 4,511 rounds).
I scraped the data from HLTV, loaded it into PostgreSQL, cleaned it and answered 10 questions.

Main question: **does money win rounds?**

## Results

- The team with more expensive equipment wins **63.5%** of rounds.
- With a $20k+ advantage it wins **91%**, with less than $5k it is almost 50/50.
- An eco round (pistols only) wins only **4.3%** against a full buy.
- The team that wins the pistol round also wins the next round **82.5%** of the time.
- FURIA won the Major without losing a match.

All results are in the report: [`report/index.html`](report/index.html) (open it in a browser).

## How it works

```
HLTV pages -> CSV files -> raw -> staging -> core -> analysis
```

- **raw**: the CSV files as they are, all columns TEXT
- **staging**: right data types, data problems fixed
- **core**: 11 tables with primary and foreign keys

Before cleaning I checked every table (`profiling/`) and found 12 problems, like duplicate players,
team names written in different ways and dates in 3 formats. They are listed in
[`docs/05-data-profiling-report.md`](docs/05-data-profiling-report.md).

## How to run

PostgreSQL 16 and pgAdmin. Run the files in `sql/` in order:

1. `01_create_database_and_schemas.sql`
2. `02_create_raw_tables.sql`
3. `03_import_raw.sql` (the server must be able to read the CSV files, see the comment in the file)
4. `04_create_staging_tables.sql`
5. `05_load_staging.sql`
6. `06_create_core_tables.sql`
7. `07_load_core.sql`

Then run `analysis/queries/analysis.sql`.

## Folders

| Folder | What is inside |
|---|---|
| `scraper/` | Node.js scripts that scraped and parsed the HLTV pages |
| `data/raw/` | the 8 CSV files |
| `sql/` | creating and loading the raw, staging and core tables |
| `profiling/` | checks on the raw data |
| `analysis/` | queries for the 10 questions |
| `docs/` | business questions and profiling report |
| `report/` | the HTML report |

Data: [HLTV.org](https://www.hltv.org), events 9303, 9304 and 8302.
