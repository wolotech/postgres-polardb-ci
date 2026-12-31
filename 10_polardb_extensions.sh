#!/usr/bin/env bash
# Pre-install the 6 extensions into template1 and $POSTGRES_DB during initdb
# so non-superuser test roles inherit them in every created or cloned database.
set -Eeuo pipefail

export PGUSER="${POSTGRES_USER:-postgres}"

for db in template1 "${POSTGRES_DB:-postgres}"; do
  psql -v ON_ERROR_STOP=1 --dbname "$db" <<-'EOSQL'
    CREATE EXTENSION IF NOT EXISTS btree_gin;
    CREATE EXTENSION IF NOT EXISTS pg_trgm;
    CREATE EXTENSION IF NOT EXISTS pg_bigm;
    CREATE EXTENSION IF NOT EXISTS pg_jieba;
    CREATE EXTENSION IF NOT EXISTS vector;
    CREATE EXTENSION IF NOT EXISTS pg_search;
EOSQL
done
