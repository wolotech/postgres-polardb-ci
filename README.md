# postgres-polardb-ci

Minimal multi-arch (`linux/amd64`, `linux/arm64`) Docker image built on top of the official `postgres:17` image, pre-installed with the 6 open-source extensions used in PolarDB PostgreSQL 17:

- `btree_gin`
- `pg_trgm`
- `pg_bigm` (`1.2`)
- `pg_jieba` (`jiebacfg`)
- `vector` (`pgvector`)
- `pg_search` (ParadeDB BM25 `0.22.6`)

During `initdb`, all 6 extensions are created in `template1` and `$POSTGRES_DB` so non-superuser CI/test roles automatically inherit them in newly created or cloned databases.

## Usage

```bash
docker pull ghcr.io/wolotech/postgres-polardb-ci:17
```

For reproducible CI and local environments, always pin the image by its immutable `@sha256:...` digest.
