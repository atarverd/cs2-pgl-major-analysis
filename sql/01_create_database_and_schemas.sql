-- 01_create_database_and_schemas.sql
-- Step A: run this ONE statement on its own, while connected to the default "postgres" database
-- (CREATE DATABASE cannot run together with other statements in a transaction).
CREATE DATABASE pgl_major_2026;

-- Step B: in pgAdmin, open a Query Tool on the new pgl_major_2026 database, then run:
CREATE SCHEMA IF NOT EXISTS raw;       -- CSVs loaded as-is, all TEXT, never modified
CREATE SCHEMA IF NOT EXISTS staging;   -- cleaned + typed, still flat (one table per raw table)
CREATE SCHEMA IF NOT EXISTS core;      -- normalized model with primary/foreign keys
