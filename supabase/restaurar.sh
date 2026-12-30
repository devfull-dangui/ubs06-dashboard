#!/usr/bin/env bash
# Restaura o backup completo num projeto NOVO e vazio do Supabase.
# Uso: bash supabase/restaurar.sh backup_completo_AAAA-MM-DD.dump
#      (com a conexão do projeto novo na variável DESTINO_URL)
#
# É o mesmo script usado no teste automático de restauração.
# Ele se recusa a rodar se o destino já tiver o schema "app" ou contas,
# para nunca escrever por cima do banco verdadeiro.
set -euo pipefail

ARQUIVO="${1:?Informe o arquivo do backup}"
: "${DESTINO_URL:?Defina DESTINO_URL com a conexão do projeto novo}"
LISTA=$(mktemp); LOG=$(mktemp)
trap 'rm -f "$LISTA" "$LOG"' EXIT

# Mensagens de erro do Postgres podem citar dados de pacientes e o log do
# GitHub é público: só são mostrados tipos de erro que não carregam valores.
rodar() {
  local etapa="$1"; shift
  if "$@" >"$LOG" 2>&1; then
    echo "OK: $etapa"
  else
    echo "FALHA: $etapa"
    grep -oE '(relation|schema|role|function|type|column|table|extension) [^ ]+ (does not exist|already exists)|permission denied for [a-z]+ [^ ]+|unsupported version|could not connect|connection to server' "$LOG" | sort -u | head -5 || true
    exit 1
  fi
}

VAZIO=$(psql "$DESTINO_URL" -X -At -c "select to_regnamespace('app') is null and not exists (select 1 from auth.users)" 2>/dev/null) \
  || { echo "FALHA: não consegui conectar ao destino"; exit 1; }
if [ "$VAZIO" != "t" ]; then
  echo "PAREI: o destino já tem o schema app ou contas. Use um projeto novo e vazio."
  exit 1
fi

# 1. Contas de login, antes de tudo: os pacientes apontam para elas.
rodar "contas (auth.users)" pg_restore -d "$DESTINO_URL" --data-only --no-owner --exit-on-error --single-transaction -n auth -t users "$ARQUIVO"
rodar "identidades (auth.identities)" pg_restore -d "$DESTINO_URL" --data-only --no-owner --exit-on-error --single-transaction -n auth -t identities "$ARQUIVO"

# 2. Schema app inteiro (tabelas, dados, regras, funções, permissões) e o
#    gatilho de auth.users que cria o perfil. DEFAULT ACL fica de fora: só
#    abriria permissões automáticas em tabelas futuras.
pg_restore -l "$ARQUIVO" | grep -vE '^;|DEFAULT ACL' \
  | grep -E ' app |SCHEMA - app |TRIGGER auth users ' > "$LISTA"
rodar "schema app e gatilho de cadastro" pg_restore -d "$DESTINO_URL" --no-owner --exit-on-error --single-transaction -L "$LISTA" "$ARQUIVO"

# 3. Tempo real (a publicação existe em todo projeto Supabase).
rodar "tempo real" psql "$DESTINO_URL" -X -q -v ON_ERROR_STOP=1 -c "
do \$\$ begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime' and not puballtables)
     and not exists (select 1 from pg_publication_tables
                     where pubname = 'supabase_realtime' and schemaname = 'app' and tablename = 'pacientes')
  then alter publication supabase_realtime add table app.pacientes; end if;
end \$\$;"
echo "Restauração concluída."
