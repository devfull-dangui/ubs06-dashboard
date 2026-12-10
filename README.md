# 🏥 UBS 06 — Dashboard de Acompanhamento

Painel web para o **acompanhamento de pacientes com Hipertensão, Diabetes e Saúde Mental** da UBS 06, feito por uma Agente Comunitária de Saúde (ACS). Substitui a planilha de Excel por um sistema com login, cadastro, status de receitas e exportação.

> 🔒 **Uso restrito à UBS 06.** Proibida a distribuição e a comercialização.

![Tela de login do dashboard](docs/preview.png)

> A imagem mostra só a tela de login; nenhum dado de paciente é exibido.

## 🚦 Legenda de status

| Status | Significado |
|---|---|
| 🔴 VENCIDA | Receita vencida: paciente precisa renovar com urgência |
| 🟡 VENCE EM BREVE | Vence nos próximos 30 dias: agendar visita |
| 🟢 A VENCER | Receita dentro do prazo |

🌐 **Site:** [devfull-dangui.github.io/ubs06-dashboard](https://devfull-dangui.github.io/ubs06-dashboard/)

## ✨ Funcionalidades

- Login, cadastro e recuperação de acesso (Supabase Auth)
- Cadastro, edição e exclusão de pacientes
- Cálculo automático de idade, próxima troca de receita e status
- Verificação de cadastro duplicado
- Exportação para Excel (`.xlsx`)

## 🛠️ Tecnologias

HTML5 · CSS3 · JavaScript (ES6+) · [Supabase](https://supabase.com) (Auth + PostgreSQL) · [SheetJS](https://sheetjs.com) (exportação)

## 🔐 Segurança e LGPD (Lei nº 13.709/2018)

Dados de saúde são **dados pessoais sensíveis** (art. 5º, II). Por isso:

- **Este repositório não contém dados de pacientes.** Arquivos `.xlsx` e `.csv` estão no `.gitignore`.
- A chave `anon` do Supabase no `app.js` é **pública por design**. A proteção dos dados vem das regras do banco (RLS), não do sigilo da chave.
- **Nunca** coloque a chave `service_role` no front-end.
- Scripts de CDN com **versão fixa e SRI** (`integrity`), e CSP restringindo origens.
- A página usa `noindex` para não aparecer em buscadores.
- Para demonstrações, use **apenas dados fictícios**.

### ✅ Checklist do banco (Supabase → SQL Editor)

```sql
-- 1. RLS ativo em todas as tabelas? (rowsecurity deve ser true)
select schemaname, tablename, rowsecurity from pg_tables where schemaname = 'app';

-- 2. Quais políticas existem?
select * from pg_policies where schemaname = 'app';

-- 3. O que o papel anônimo (sem login) consegue fazer? (o ideal é nada)
select grantee, privilege_type
from information_schema.role_table_grants
where table_schema = 'app' and grantee = 'anon';
```

Cada ACS deve enxergar **apenas os pacientes que cadastrou** (política com `auth.uid() = user_id`).

## ▶️ Como rodar

Site estático, sem build:

```bash
git clone https://github.com/devfull-dangui/ubs06-dashboard.git
cd ubs06-dashboard
npx serve .
```

## 📁 Estrutura

```
├── index.html   # telas e estrutura
├── style.css    # estilos
├── app.js       # lógica e acesso ao Supabase
└── README.md
```

## 👩‍💻 Autoria

Feito por **Deborah Aline Dangui** · [Portfólio](https://devfull-dangui.com)
