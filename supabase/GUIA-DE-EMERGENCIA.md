# Guia de emergência: recuperar o Dashboard

## Primeiro: qual é o problema?

| O que aconteceu | O que fazer |
|---|---|
| Projeto pausado | No painel do Supabase, **Resume project**. Não precisa de backup. |
| Site fora do ar, banco funcionando | Confira **Actions** no GitHub. Não precisa de backup. |
| Alguém apagou ou alterou pacientes por engano | **Não siga este guia ainda.** Peça ajuda: dá para recuperar só o que falta. |
| Projeto apagado, corrompido ou inacessível | Siga os passos abaixo. |

O que se perde: tudo que foi cadastrado depois do último backup (feito todo dia, à noite).

## Restaurar num projeto novo

**1. Crie um projeto novo no Supabase**
- Região São Paulo e senha do banco forte, guardada.
- Não crie tabelas nem contas nele.

**2. Guarde a conexão no GitHub**
- No Supabase: **Connect → Session pooler** (porta 5432). Copie e troque `[YOUR-PASSWORD]` pela senha.
- No GitHub: **Settings → Secrets and variables → Actions → New repository secret**.
- Nome: `SUPABASE_DB_URL_NOVO`. Nunca cole essa conexão em outro lugar.

**3. Restaure**
- **Actions → EMERGÊNCIA — Restaurar em projeto novo → Run workflow**.
- Digite `RESTAURAR`. No fim, todas as linhas devem ser `OK`.
- Se aparecer `PAREI`, o destino não está vazio. Nada foi alterado.

**4. Refaça as configurações do painel** (elas não vão no backup)
- [ ] **API / Data API:** adicionar `app` em *Exposed schemas*
- [ ] **Authentication → Email:** SMTP do Resend, com uma chave nova
- [ ] **Authentication → Email → Templates:** texto em português
- [ ] **Authentication → URL Configuration:** endereço do site
- [ ] **Authentication → Attack Protection:** CAPTCHA com a chave secreta do Turnstile
- [ ] **Authentication → Sign In / Providers → Email:** senha mínima 10 e *Confirm email* como estava

**5. Aponte o site para o projeto novo**
- `app.js`: trocar `SUPA_URL` e `SUPA_KEY` (a chave **anon**, nunca a `service_role`).
- `index.html`: trocar o endereço do Supabase nos dois lugares da CSP (`https://` e `wss://`).

**6. Teste**
- Entre com a sua conta: a senha é a mesma de antes, e os seus pacientes devem aparecer.
- Crie uma conta de teste: ela deve ficar aguardando aprovação. Depois, apague.

**7. Finalize**
- Troque o secret `SUPABASE_DB_URL` pela conexão nova, para backup e keep-alive voltarem.
- Apague o secret `SUPABASE_DB_URL_NOVO`.
- Rode o backup à mão em **Actions**.

Todas as ACS precisarão entrar de novo, com a mesma senha.

## Se houve vazamento ou acesso indevido

Antes de restaurar, troque as senhas e chaves do Supabase, GitHub, Cloudflare e Resend.
Avise a gestão da UBS: incidentes com dados de saúde podem exigir comunicação à ANPD e aos titulares (LGPD, art. 48).
