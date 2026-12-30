#!/usr/bin/env bash
# Gera o backup completo. Uso: DATABASE_URL=... bash backup-completo.sh arquivo.dump
# Sessões, tokens e logs do auth ficam de fora: são temporários e sensíveis.
set -euo pipefail
ARQUIVO="${1:?Informe o nome do arquivo}"
pg_dump "$DATABASE_URL" -Fc -Z9 --no-owner -n app -n auth \
  --exclude-table-data='auth.sessions' \
  --exclude-table-data='auth.refresh_tokens' \
  --exclude-table-data='auth.one_time_tokens' \
  --exclude-table-data='auth.flow_state' \
  --exclude-table-data='auth.mfa_*' \
  --exclude-table-data='auth.audit_log_entries' \
  --exclude-table-data='auth.saml_*' \
  --exclude-table-data='auth.oauth_*' \
  --exclude-table-data='auth.webauthn_*' \
  -f "$ARQUIVO"
for t in 'auth users' 'auth identities' 'app pacientes' 'app profiles' 'app acessos_aprovados'; do
  pg_restore -l "$ARQUIVO" | grep -q "TABLE DATA $t " || { echo "::error::Backup sem a tabela $t."; exit 1; }
done
pg_restore -l "$ARQUIVO" | grep -q 'TRIGGER auth users ' || { echo "::error::Backup sem o gatilho de cadastro."; exit 1; }
echo "Backup completo gerado e conferido."
