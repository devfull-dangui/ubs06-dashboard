#!/usr/bin/env bash
# SÓ PARA O TESTE: deixa um Postgres comum parecido com um projeto novo do
# Supabase (papéis e schema auth vazio, com a estrutura vinda do próprio backup).
set -euo pipefail
ARQUIVO="${1:?Informe o arquivo do backup}"
: "${DESTINO_URL:?}"
psql "$DESTINO_URL" -X -q -v ON_ERROR_STOP=1 <<'SQL'
do $$ declare r text; begin
  foreach r in array array['anon','authenticated','service_role','authenticator','dashboard_user',
    'supabase_admin','supabase_auth_admin','supabase_storage_admin','supabase_realtime_admin','supabase_read_only_user','supabase_etl_admin'] loop
    if to_regrole(r) is null then execute format('create role %I', r); end if;
  end loop;
end $$;
alter role service_role bypassrls;
create schema extensions;
create extension if not exists pgcrypto schema extensions;
create extension if not exists "uuid-ossp" schema extensions;
create publication supabase_realtime;
create schema auth;
grant usage on schema auth to anon, authenticated, service_role;
SQL
LISTA=$(mktemp); LOG=$(mktemp); trap 'rm -f "$LISTA" "$LOG"' EXIT
# Estrutura do auth, sem dados e sem gatilhos (que dependem do schema app).
pg_restore -l "$ARQUIVO" | grep -vE '^;|TABLE DATA|SEQUENCE SET|DEFAULT ACL|SCHEMA - | TRIGGER | ACL |COMMENT - ' | grep ' auth ' > "$LISTA"
if ! pg_restore -d "$DESTINO_URL" --no-owner --exit-on-error -L "$LISTA" "$ARQUIVO" >"$LOG" 2>&1; then
  echo "FALHA: estrutura do auth"
  grep -oE '(relation|schema|role|function|type|column|extension) [^ ]+ (does not exist|already exists)|permission denied for [a-z]+ [^ ]+' "$LOG" | sort -u | head -5 || true
  exit 1
fi
echo "OK: banco temporário preparado"
