# Clean official PostgreSQL 17 image pre-installed with 6 full-text / vector search extensions:
#   btree_gin, pg_trgm, pg_bigm (1.2), pg_jieba (1.1.x), vector (pgvector), pg_search (ParadeDB 0.22.6)

FROM postgres:17@sha256:00bac32e99d4924150fa2a55aa5ae7ef0cea493b04f9484af55219ca20152a57 AS builder

# renovate: datasource=github-tags depName=pgbigm/pg_bigm versioning=loose
ARG PG_BIGM_VERSION=v1.2-20261118
# renovate: datasource=github-tags depName=jaiminpan/pg_jieba
ARG PG_JIEBA_VERSION=v2.0.1

RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential \
      ca-certificates \
      cmake \
      git \
      libicu-dev \
      postgresql-server-dev-17 \
    && rm -rf /var/lib/apt/lists/*

# Build pg_bigm (2-gram GIN for CJK & substring search)
RUN git clone --depth 1 --branch "${PG_BIGM_VERSION}" https://github.com/pgbigm/pg_bigm.git /tmp/pg_bigm \
    && make -C /tmp/pg_bigm USE_PGXS=1 with_llvm=no -j"$(nproc)" \
    && make -C /tmp/pg_bigm USE_PGXS=1 with_llvm=no install DESTDIR=/staging \
    && rm -rf /tmp/pg_bigm

# Build pg_jieba (Chinese full-text search configuration `jiebacfg`)
RUN git clone --depth 1 --branch "${PG_JIEBA_VERSION}" --recurse-submodules --shallow-submodules \
      https://github.com/jaiminpan/pg_jieba.git /tmp/pg_jieba \
    && cmake -S /tmp/pg_jieba -B /tmp/pg_jieba/build \
         -DCMAKE_BUILD_TYPE=Release \
         -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
         -DPostgreSQL_TYPE_INCLUDE_DIR=/usr/include/postgresql/17/server \
    && cmake --build /tmp/pg_jieba/build -j"$(nproc)" \
    && DESTDIR=/staging cmake --install /tmp/pg_jieba/build \
    && rm -rf /tmp/pg_jieba

FROM postgres:17@sha256:00bac32e99d4924150fa2a55aa5ae7ef0cea493b04f9484af55219ca20152a57

ARG TARGETARCH
# renovate: datasource=github-releases depName=paradedb/paradedb extractVersion=^v(?<version>.+)$
ARG PG_SEARCH_VERSION=0.22.6

LABEL org.opencontainers.image.source="https://github.com/wolotech/postgres-polardb-ci"
LABEL org.opencontainers.image.description="Clean PostgreSQL 17 CI image aligned with PolarDB extensions (btree_gin, pg_trgm, pg_bigm, pg_jieba, vector, pg_search)"
LABEL org.opencontainers.image.licenses="PostgreSQL"

# Install pgvector (PGDG apt) and ParadeDB pg_search (official GitHub release .deb for Debian Trixie)
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates \
      curl \
      postgresql-17-pgvector \
    && curl -fsSL -o /tmp/pg_search.deb \
         "https://github.com/paradedb/paradedb/releases/download/v${PG_SEARCH_VERSION}/postgresql-17-pg-search_${PG_SEARCH_VERSION}-1PARADEDB-trixie_${TARGETARCH}.deb" \
    && apt-get install -y --no-install-recommends /tmp/pg_search.deb \
    && rm -f /tmp/pg_search.deb \
    && apt-get purge -y --auto-remove curl \
    && rm -rf /var/lib/apt/lists/*

COPY --from=builder /staging/ /

RUN sed -i "s/^#shared_preload_libraries = .*/shared_preload_libraries = 'pg_search'/" \
      /usr/share/postgresql/17/postgresql.conf.sample

COPY 10_polardb_extensions.sh /docker-entrypoint-initdb.d/10_polardb_extensions.sh
RUN chmod 0755 /docker-entrypoint-initdb.d/10_polardb_extensions.sh
