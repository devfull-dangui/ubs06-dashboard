-- Confere um banco recém-restaurado. Mostra só OK ou FALHA, nunca dados.
-- Tudo roda numa transação desfeita no final.
\set ON_ERROR_STOP 1
begin;

create function pg_temp.conferir(nome text, passou boolean) returns void
language plpgsql as $$
begin
  if passou is not true then raise exception 'FALHA: %', nome; end if;
  raise notice 'OK: %', nome;
end $$;

select pg_temp.conferir('há contas, perfis, aprovações e pacientes',
  exists (select 1 from auth.users) and exists (select 1 from app.profiles)
  and exists (select 1 from app.acessos_aprovados) and exists (select 1 from app.pacientes));
select pg_temp.conferir('todo paciente está ligado a uma conta',
  not exists (select 1 from app.pacientes p left join auth.users u on u.id = p.acs_id where u.id is null));
select pg_temp.conferir('toda conta aprovada existe',
  not exists (select 1 from app.acessos_aprovados a left join auth.users u on u.id = a.user_id where u.id is null));
select pg_temp.conferir('contas têm senha (hash) e identidade',
  not exists (select 1 from auth.users u where coalesce(u.encrypted_password, '') = ''
              or not exists (select 1 from auth.identities i where i.user_id = u.id)));
select pg_temp.conferir('RLS ativo em todas as tabelas do app',
  not exists (select 1 from pg_class where relnamespace = 'app'::regnamespace and relkind = 'r' and not relrowsecurity));
select pg_temp.conferir('trava de aprovação em pacientes e perfis',
  (select count(*) = 2 from pg_policies where schemaname = 'app' and policyname = 'exige_aprovacao' and permissive = 'RESTRICTIVE'));
select pg_temp.conferir('visitante sem acesso às tabelas',
  not has_table_privilege('anon', 'app.pacientes', 'select')
  and not has_table_privilege('anon', 'app.profiles', 'select'));
select pg_temp.conferir('conta logada tem as permissões de uso',
  has_schema_privilege('authenticated', 'app', 'usage')
  and has_table_privilege('authenticated', 'app.pacientes', 'select,insert,update,delete')
  and has_function_privilege('authenticated', 'app.acesso_aprovado()', 'execute'));

-- Cada ACS aprovada vê exatamente os pacientes que cadastrou.
do $$
declare r record; vistos bigint;
begin
  for r in select a.user_id, (select count(*) from app.pacientes p where p.acs_id = a.user_id) as dela
           from app.acessos_aprovados a loop
    perform set_config('request.jwt.claim.sub', r.user_id::text, true);
    perform set_config('request.jwt.claims', json_build_object('sub', r.user_id, 'role', 'authenticated')::text, true);
    set local role authenticated;
    select count(*) into vistos from app.pacientes;
    reset role;
    if vistos <> r.dela then raise exception 'FALHA: ACS vê só os próprios pacientes'; end if;
  end loop;
  raise notice 'OK: ACS vê só os próprios pacientes';
end $$;

-- Conta nova: o gatilho cria o perfil, e ela não vê nada sem aprovação.
do $$
declare novo uuid := gen_random_uuid(); vistos bigint;
begin
  insert into auth.users (id, email, raw_user_meta_data, aud, role)
  values (novo, 'teste-restauracao@exemplo.invalid', '{"nome":"Teste","setor":"Teste"}', 'authenticated', 'authenticated');
  if not exists (select 1 from app.profiles where id = novo) then
    raise exception 'FALHA: gatilho cria o perfil no cadastro';
  end if;
  raise notice 'OK: gatilho cria o perfil no cadastro';
  perform set_config('request.jwt.claim.sub', novo::text, true);
  perform set_config('request.jwt.claims', json_build_object('sub', novo, 'role', 'authenticated')::text, true);
  set local role authenticated;
  select (select count(*) from app.pacientes) + (select count(*) from app.profiles) into vistos;
  reset role;
  if vistos <> 0 then raise exception 'FALHA: conta sem aprovação não vê nada'; end if;
  raise notice 'OK: conta sem aprovação não vê nada';
end $$;

rollback;
