-- UBS 06: conta nova só tem acesso depois de aprovada.
-- Rode inteiro no SQL Editor do Supabase, ANTES de publicar o app.js novo.
-- Não lê nem altera pacientes. Se algo der erro, nada é aplicado.
begin;

-- 1. Lista de contas aprovadas. Ninguém acessa pelo site: só você, no painel.
create table app.acessos_aprovados (
  user_id uuid primary key references auth.users (id) on delete cascade,
  aprovado_em timestamptz not null default now()
);
alter table app.acessos_aprovados enable row level security;
revoke all on app.acessos_aprovados from public, anon, authenticated;

-- 2. Mantém o acesso das contas que já existem hoje.
insert into app.acessos_aprovados (user_id) select id from auth.users;

-- 3. Responde só "a conta logada está aprovada?".
create function app.acesso_aprovado()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from app.acessos_aprovados
    where user_id = (select auth.uid())
  );
$$;
revoke all on function app.acesso_aprovado() from public, anon;
grant execute on function app.acesso_aprovado() to authenticated;

-- 4. Trava somada às políticas atuais (restrictive = precisa passar nas duas).
create policy exige_aprovacao on app.pacientes
  as restrictive for all to authenticated
  using ((select app.acesso_aprovado()))
  with check ((select app.acesso_aprovado()));

create policy exige_aprovacao on app.profiles
  as restrictive for all to authenticated
  using ((select app.acesso_aprovado()))
  with check ((select app.acesso_aprovado()));

-- 5. Visitante sem login não lê nem altera nenhuma tabela.
revoke all on app.pacientes, app.profiles from anon;

commit;
