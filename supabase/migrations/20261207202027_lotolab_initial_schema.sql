begin;

create type public.app_role as enum ('user', 'owner');
create type public.subscription_status as enum ('trial', 'active', 'past_due', 'canceled', 'expired');
create type public.cobranca_status as enum ('pendente', 'confirmada', 'recebida', 'vencida', 'estornada', 'cancelada');
create type public.exclusao_status as enum ('pendente', 'concluida', 'rejeitada');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  role public.app_role not null default 'user',
  analises_gratis_restantes integer not null default 3 check (analises_gratis_restantes >= 0),
  asaas_customer_id text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  provider text not null,
  provider_customer_id text,
  provider_subscription_id text unique,
  purchase_token text,
  plan_code text not null,
  status public.subscription_status not null,
  valid_until timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index subscriptions_purchase_token_unique_idx
  on public.subscriptions (purchase_token)
  where purchase_token is not null;
create index subscriptions_user_idx on public.subscriptions (user_id, valid_until desc);

create table public.cobrancas (
  id text primary key,
  user_id uuid references auth.users(id) on delete set null,
  email text not null,
  plano text not null,
  valor numeric(10,2) not null check (valor > 0),
  metodo text not null check (metodo in ('PIX', 'CREDIT_CARD', 'BOLETO', 'UNDEFINED')),
  status public.cobranca_status not null default 'pendente',
  url_pagamento text,
  vence_em date,
  criada_em timestamptz not null default now(),
  paga_em timestamptz,
  evento_bruto jsonb
);
create index cobrancas_user_idx on public.cobrancas (user_id, criada_em desc);
create index cobrancas_email_idx on public.cobrancas (email);
create index cobrancas_status_idx on public.cobrancas (status);

create table public.audit_logs (
  id bigint generated always as identity primary key,
  actor_id uuid references auth.users(id) on delete set null,
  action text not null,
  target_user_id uuid references auth.users(id) on delete set null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index audit_logs_actor_idx on public.audit_logs (actor_id, created_at desc);
create index audit_logs_target_idx on public.audit_logs (target_user_id, created_at desc);

create table public.visitor_leads (
  id uuid primary key default gen_random_uuid(),
  name text,
  email text unique,
  phone text,
  marketing_consent boolean not null default false,
  consent_at timestamptz,
  notes text,
  consent boolean not null default false,
  source text not null default 'visitor_trial',
  created_at timestamptz not null default now(),
  check (email is not null or phone is not null),
  check (email is null or char_length(email) between 5 and 254),
  check (name is null or char_length(name) between 2 and 120),
  check (phone is null or char_length(phone) between 8 and 20),
  check (not marketing_consent or consent_at is not null)
);
create index visitor_leads_phone_idx on public.visitor_leads (phone);

create table public.eventos_uso (
  id bigint generated always as identity primary key,
  aparelho uuid not null,
  email text,
  evento text not null check (char_length(evento) between 1 and 40),
  detalhe text check (detalhe is null or char_length(detalhe) <= 80),
  modalidade text,
  criado_em timestamptz not null default now()
);
create index eventos_uso_data_idx on public.eventos_uso (criado_em desc);

create table public.carteira_apostas (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  bilhete_id text not null,
  modalidade text not null check (modalidade in ('megasena', 'lotofacil', 'quina', 'lotomania', 'diadesorte')),
  nome text not null,
  dezenas integer[] not null,
  data text,
  concurso_alvo text,
  custo numeric(10,2) not null default 5.00,
  premio_ganho numeric(10,2) not null default 0,
  conferido boolean not null default false,
  status text not null default 'Aguardando sorteio',
  registrado_como_jogado boolean not null default true,
  metadata jsonb not null default '{}'::jsonb,
  data_registro timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, bilhete_id)
);
create index carteira_apostas_user_idx on public.carteira_apostas (user_id, created_at desc);
create index carteira_apostas_concurso_idx on public.carteira_apostas (concurso_alvo);

create table public.boloes_usuarios (
  user_id uuid primary key references auth.users(id) on delete cascade,
  dados jsonb not null default '[]'::jsonb,
  atualizado_em timestamptz not null default now()
);

create table public.concursos_historico (
  modalidade text not null check (modalidade in ('megasena', 'lotofacil', 'quina', 'lotomania', 'diadesorte')),
  concurso integer not null check (concurso > 0),
  data_apuracao date not null,
  dezenas smallint[] not null check (array_length(dezenas, 1) between 6 and 20),
  acumulado boolean not null default false,
  rateio jsonb not null default '[]'::jsonb,
  sincronizado_em timestamptz not null default now(),
  primary key (modalidade, concurso)
);
create index concursos_historico_recentes_idx
  on public.concursos_historico (modalidade, concurso desc);

create table public.sorteios_cache (
  modalidade text primary key check (modalidade in ('megasena', 'lotofacil')),
  proximo_concurso integer not null check (proximo_concurso > 0),
  premio_estimado bigint not null check (premio_estimado > 0),
  data_atualizacao timestamptz not null default now()
);
create index sorteios_cache_atualizacao_idx on public.sorteios_cache (data_atualizacao);

create table public.codigos_vip (
  id uuid primary key default gen_random_uuid(),
  codigo text not null unique,
  nome text not null,
  dias integer check (dias is null or dias > 0),
  usos_max integer not null default 1 check (usos_max > 0),
  ativo boolean not null default true,
  criado_em timestamptz not null default now()
);

create table public.resgates_vip (
  id uuid primary key default gen_random_uuid(),
  codigo_id uuid not null references public.codigos_vip(id) on delete cascade,
  aparelho uuid not null,
  contato text,
  resgatado_em timestamptz not null default now(),
  unique (codigo_id, aparelho)
);

create table public.push_subscriptions (
  endpoint text primary key,
  p256dh text not null,
  auth text not null,
  user_id uuid references auth.users(id) on delete cascade,
  plataforma text not null default 'web',
  preferencias jsonb not null default '{"resultados":true,"acumulados":true,"conteudo":false,"modalidades":["megasena"]}'::jsonb,
  ativo boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index push_subscriptions_ativo_idx on public.push_subscriptions (ativo) where ativo;

create table public.push_weekly_usage (
  endpoint text primary key references public.push_subscriptions(endpoint) on delete cascade,
  week_start date not null,
  total integer not null check (total between 1 and 7),
  resultados_dias date[] not null default '{}'::date[],
  conteudo_total integer not null default 0 check (conteudo_total between 0 and 1)
);

create table public.tokens_whatsapp (
  id uuid primary key default gen_random_uuid(),
  telefone text not null,
  codigo_hash text not null,
  tentativas integer not null default 0,
  expira_em timestamptz not null,
  validado_em timestamptz,
  criado_em timestamptz not null default now()
);
create index tokens_whatsapp_telefone_idx on public.tokens_whatsapp (telefone, criado_em desc);

create table public.exclusao_solicitacoes (
  id uuid primary key default gen_random_uuid(),
  email text not null check (char_length(email) between 5 and 254),
  motivo text check (motivo is null or char_length(motivo) <= 1000),
  origem text not null default 'web' check (origem in ('web', 'app')),
  status public.exclusao_status not null default 'pendente',
  solicitado_em timestamptz not null default now(),
  processado_em timestamptz,
  observacao text
);
create index exclusao_solicitacoes_status_idx
  on public.exclusao_solicitacoes (status, solicitado_em);
create index exclusao_solicitacoes_email_idx on public.exclusao_solicitacoes (email);

create table public.user_telemetria_logs (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  user_email text,
  user_nome text,
  tipo_usuario text,
  acao text not null,
  modalidade text,
  dezenas integer[] not null default '{}'::integer[],
  score numeric,
  testes_ok smallint,
  dispositivo text,
  detalhes jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index user_telemetria_logs_user_idx on public.user_telemetria_logs (user_id);
create index user_telemetria_logs_created_idx on public.user_telemetria_logs (created_at desc);

create table public.telemetry_errors (
  id bigint generated always as identity primary key,
  tipo text not null,
  mensagem text not null,
  arquivo text,
  linha integer,
  coluna integer,
  stack text,
  url text,
  user_agent text,
  tela text,
  data_hora timestamptz not null default now(),
  user_id uuid references auth.users(id) on delete cascade default auth.uid(),
  created_at timestamptz not null default now()
);
create index telemetry_errors_created_idx on public.telemetry_errors (created_at desc);

create view public.painel_uso_por_pessoa
with (security_invoker = true) as
select coalesce(max(email), aparelho::text) as pessoa,
       count(*) as eventos,
       count(*) filter (where evento = 'gerou_jogo') as jogos_gerados,
       count(*) filter (where evento = 'salvou_jogo') as jogos_salvos,
       min(criado_em) as primeiro_uso,
       max(criado_em) as ultimo_uso
  from public.eventos_uso
 group by aparelho;

create or replace function public.is_owner()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
      from public.profiles
     where id = auth.uid()
       and role = 'owner'::public.app_role
  );
$$;
revoke all on function public.is_owner() from public, anon;
grant execute on function public.is_owner() to authenticated;

create or replace function public.criar_perfil_usuario()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'full_name', ''))
  on conflict (id) do nothing;
  return new;
end;
$$;
revoke all on function public.criar_perfil_usuario() from public, anon, authenticated;

create trigger ao_criar_usuario
after insert on auth.users
for each row execute function public.criar_perfil_usuario();

create or replace function public.consumir_analise_gratis()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  restantes integer;
begin
  update public.profiles
     set analises_gratis_restantes = analises_gratis_restantes - 1
   where id = auth.uid()
     and analises_gratis_restantes > 0
  returning analises_gratis_restantes into restantes;
  return restantes;
end;
$$;
revoke all on function public.consumir_analise_gratis() from public, anon;
grant execute on function public.consumir_analise_gratis() to authenticated;

create or replace function public.painel_dono()
returns json
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not public.is_owner() then
    raise exception 'acesso negado' using errcode = '42501';
  end if;

  return json_build_object(
    'cadastros', (select count(*) from public.visitor_leads where coalesce(source, '') <> 'teste_instalacao'),
    'aparelhos', (select count(distinct aparelho) from public.eventos_uso),
    'ativos_7d', (select count(distinct aparelho) from public.eventos_uso where criado_em > now() - interval '7 days'),
    'jogos_gerados', (select count(*) from public.eventos_uso where evento = 'gerou_jogo'),
    'jogos_salvos', (select count(*) from public.eventos_uso where evento = 'salvou_jogo'),
    'pagamentos', (select count(*) from public.cobrancas where status in ('confirmada', 'recebida')),
    'receita', (select coalesce(sum(valor), 0) from public.cobrancas where status in ('confirmada', 'recebida')),
    'exclusoes', (select count(*) from public.exclusao_solicitacoes where status = 'pendente'),
    'contatos', (
      select coalesce(json_agg(c), '[]'::json)
        from (
          select name as nome, email, phone as celular, marketing_consent as novidades, created_at as criado_em
            from public.visitor_leads
           where coalesce(source, '') <> 'teste_instalacao'
           order by created_at desc
           limit 500
        ) c
    ),
    'uso', (select coalesce(json_agg(u), '[]'::json) from (select * from public.painel_uso_por_pessoa limit 500) u),
    'fila_exclusao', (
      select coalesce(json_agg(f), '[]'::json)
        from (
          select email as contato, origem, solicitado_em
            from public.exclusao_solicitacoes
           where status = 'pendente'
           order by solicitado_em
        ) f
    )
  );
end;
$$;
revoke all on function public.painel_dono() from public, anon;
grant execute on function public.painel_dono() to authenticated;

create or replace function public.resgatar_codigo_vip(p_codigo text, p_aparelho uuid, p_contato text default null)
returns json
language plpgsql
security definer
set search_path = ''
as $$
declare
  vip public.codigos_vip%rowtype;
  resgate public.resgates_vip%rowtype;
  usados integer;
begin
  select * into vip
    from public.codigos_vip
   where codigo = upper(trim(p_codigo))
     and ativo;
  if not found then return json_build_object('ok', false); end if;

  perform pg_advisory_xact_lock(hashtext(vip.id::text));
  select * into resgate
    from public.resgates_vip
   where codigo_id = vip.id
     and aparelho = p_aparelho;

  if not found then
    select count(*) into usados from public.resgates_vip where codigo_id = vip.id;
    if usados >= vip.usos_max then
      return json_build_object('ok', false, 'motivo', 'usado');
    end if;
    insert into public.resgates_vip (codigo_id, aparelho, contato)
    values (vip.id, p_aparelho, left(p_contato, 254))
    returning * into resgate;
  end if;

  if vip.dias is not null and resgate.resgatado_em + make_interval(days => vip.dias) < now() then
    return json_build_object('ok', false, 'motivo', 'expirado');
  end if;

  return json_build_object(
    'ok', true,
    'nome', vip.nome,
    'valido_ate', case when vip.dias is null then null else resgate.resgatado_em + make_interval(days => vip.dias) end
  );
end;
$$;
revoke all on function public.resgatar_codigo_vip(text, uuid, text) from public;
grant execute on function public.resgatar_codigo_vip(text, uuid, text) to anon, authenticated;

create or replace function public.criar_codigo_vip(p_nome text, p_dias integer, p_usos integer default 1)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  novo text := 'VIP-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 12));
begin
  if not public.is_owner() then
    raise exception 'acesso negado' using errcode = '42501';
  end if;
  if length(trim(coalesce(p_nome, ''))) not between 1 and 120
     or (p_dias is not null and p_dias <= 0)
     or p_usos is null
     or p_usos not between 1 and 1000 then
    raise exception 'parâmetros inválidos' using errcode = '22023';
  end if;
  insert into public.codigos_vip (codigo, nome, dias, usos_max)
  values (novo, left(trim(p_nome), 120), p_dias, p_usos);
  return novo;
end;
$$;
revoke all on function public.criar_codigo_vip(text, integer, integer) from public, anon;
grant execute on function public.criar_codigo_vip(text, integer, integer) to authenticated;

create or replace function public.criar_codigo_vip_personalizado(
  p_codigo text,
  p_nome text,
  p_dias integer,
  p_usos integer default 1
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  novo_codigo text := upper(trim(coalesce(p_codigo, '')));
  nome_campanha text := trim(coalesce(p_nome, ''));
begin
  if not public.is_owner() then
    raise exception 'acesso negado' using errcode = '42501';
  end if;
  if novo_codigo !~ '^[A-Z0-9][A-Z0-9-]{2,31}$'
     or length(nome_campanha) not between 1 and 120
     or (p_dias is not null and p_dias <= 0)
     or p_usos is null
     or p_usos not between 1 and 1000 then
    raise exception 'parâmetros inválidos' using errcode = '22023';
  end if;
  insert into public.codigos_vip (codigo, nome, dias, usos_max)
  values (novo_codigo, nome_campanha, p_dias, p_usos);
  return novo_codigo;
end;
$$;
revoke all on function public.criar_codigo_vip_personalizado(text, text, integer, integer) from public, anon;
grant execute on function public.criar_codigo_vip_personalizado(text, text, integer, integer) to authenticated;

create or replace function public.listar_codigos_vip()
returns json
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not public.is_owner() then
    raise exception 'acesso negado' using errcode = '42501';
  end if;
  return (
    select coalesce(json_agg(l), '[]'::json)
      from (
        select c.codigo, c.nome, c.dias, c.usos_max, c.ativo, c.criado_em,
               (select count(*) from public.resgates_vip r where r.codigo_id = c.id) as usos
          from public.codigos_vip c
         order by c.criado_em desc
      ) l
  );
end;
$$;
revoke all on function public.listar_codigos_vip() from public, anon;
grant execute on function public.listar_codigos_vip() to authenticated;

create or replace function public.alterar_codigo_vip(p_codigo text, p_ativo boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_owner() then
    raise exception 'acesso negado' using errcode = '42501';
  end if;
  update public.codigos_vip set ativo = p_ativo where codigo = p_codigo;
end;
$$;
revoke all on function public.alterar_codigo_vip(text, boolean) from public, anon;
grant execute on function public.alterar_codigo_vip(text, boolean) to authenticated;

create or replace function public.vagas_promo_lancamento()
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select greatest(0, 100 - count(*))::integer
    from public.subscriptions
   where plan_code = 'mensal'
     and provider_subscription_id like 'sub_%';
$$;
revoke all on function public.vagas_promo_lancamento() from public;
grant execute on function public.vagas_promo_lancamento() to anon, authenticated;

create or replace function public.registrar_push_subscription(
  p_endpoint text,
  p_p256dh text,
  p_auth text,
  p_plataforma text,
  p_preferencias jsonb
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  preferencias_validas jsonb;
  modalidades_validas jsonb;
begin
  if p_endpoint is null or length(p_endpoint) < 20 or p_p256dh is null or p_auth is null then
    return false;
  end if;

  select coalesce(jsonb_agg(modalidade), '["megasena"]'::jsonb)
    into modalidades_validas
    from (
      select distinct value as modalidade
        from jsonb_array_elements_text(
          case
            when jsonb_typeof(p_preferencias -> 'modalidades') = 'array'
              then p_preferencias -> 'modalidades'
            else '[]'::jsonb
          end
        ) as item(value)
       where value in ('megasena', 'lotofacil')
    ) selecionadas;

  preferencias_validas := jsonb_build_object(
    'resultados', coalesce(p_preferencias -> 'resultados' = 'true'::jsonb, false),
    'acumulados', coalesce(p_preferencias -> 'acumulados' = 'true'::jsonb, false),
    'conteudo', coalesce(p_preferencias -> 'conteudo' = 'true'::jsonb, false),
    'modalidades', modalidades_validas
  );

  insert into public.push_subscriptions (
    endpoint, p256dh, auth, user_id, plataforma, preferencias, ativo, updated_at
  )
  values (
    p_endpoint, p_p256dh, p_auth, auth.uid(), coalesce(p_plataforma, 'web'), preferencias_validas, true, now()
  )
  on conflict (endpoint) do update
    set p256dh = excluded.p256dh,
        auth = excluded.auth,
        user_id = coalesce(auth.uid(), public.push_subscriptions.user_id),
        plataforma = excluded.plataforma,
        preferencias = excluded.preferencias,
        ativo = true,
        updated_at = now();

  return true;
end;
$$;

create or replace function public.registrar_push_subscription(
  p_endpoint text,
  p_p256dh text,
  p_auth text,
  p_plataforma text default 'web'
)
returns boolean
language sql
security definer
set search_path = ''
as $$
  select public.registrar_push_subscription(
    p_endpoint,
    p_p256dh,
    p_auth,
    p_plataforma,
    '{"resultados":true,"acumulados":true,"conteudo":false,"modalidades":["megasena"]}'::jsonb
  );
$$;

create or replace function public.desativar_push_subscription(p_endpoint text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_endpoint is null or length(p_endpoint) < 20 then
    return false;
  end if;
  delete from public.push_subscriptions
   where endpoint = p_endpoint
     and user_id is not distinct from auth.uid();
  return found;
end;
$$;

create or replace function public.reservar_push_semanal(
  p_endpoint text,
  p_categoria text,
  p_limite integer default 7
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  semana_atual date := date_trunc('week', now() at time zone 'America/Sao_Paulo')::date;
  data_atual date := (now() at time zone 'America/Sao_Paulo')::date;
  total_reservado integer;
begin
  if p_endpoint is null
     or length(p_endpoint) < 20
     or p_categoria is null
     or p_categoria not in ('resultado', 'acumulado', 'conteudo')
     or p_limite is null
     or p_limite < 1
     or p_limite > 7 then
    raise exception 'parâmetros inválidos para reserva de notificação';
  end if;

  if not exists (
    select 1 from public.push_subscriptions
     where endpoint = p_endpoint and ativo = true
  ) then
    return false;
  end if;

  insert into public.push_weekly_usage (
    endpoint, week_start, total, resultados_dias, conteudo_total
  )
  values (
    p_endpoint,
    semana_atual,
    1,
    case when p_categoria = 'conteudo' then '{}'::date[] else array[data_atual] end,
    case when p_categoria = 'conteudo' then 1 else 0 end
  )
  on conflict (endpoint) do update
    set week_start = excluded.week_start,
        total = case
          when public.push_weekly_usage.week_start = excluded.week_start
            then public.push_weekly_usage.total + 1
          else 1
        end,
        resultados_dias = case
          when public.push_weekly_usage.week_start <> excluded.week_start
            then excluded.resultados_dias
          when p_categoria = 'conteudo'
            then public.push_weekly_usage.resultados_dias
          else array_append(public.push_weekly_usage.resultados_dias, data_atual)
        end,
        conteudo_total = case
          when public.push_weekly_usage.week_start <> excluded.week_start
            then case when p_categoria = 'conteudo' then 1 else 0 end
          when p_categoria = 'conteudo'
            then public.push_weekly_usage.conteudo_total + 1
          else public.push_weekly_usage.conteudo_total
        end
  where (
      public.push_weekly_usage.week_start <> excluded.week_start
      or public.push_weekly_usage.total < p_limite
    )
    and (
      p_categoria <> 'conteudo'
      or public.push_weekly_usage.week_start <> excluded.week_start
      or public.push_weekly_usage.conteudo_total < 1
    )
    and (
      p_categoria = 'conteudo'
      or public.push_weekly_usage.week_start <> excluded.week_start
      or (
        public.push_weekly_usage.total - public.push_weekly_usage.conteudo_total < 6
        and not (data_atual = any(public.push_weekly_usage.resultados_dias))
      )
    )
  returning total into total_reservado;

  return found;
end;
$$;

create or replace function public.trg_expurgar_dados_usuario_orfa()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid text := old.id::text;
  v_email text := lower(coalesce(old.email, ''));
begin
  delete from public.carteira_apostas
   where user_id = v_uid
      or (v_email <> '' and lower(user_id) = v_email);

  delete from public.user_telemetria_logs
   where user_id = v_uid
      or (v_email <> '' and lower(coalesce(user_email, '')) = v_email);

  if v_email <> '' then
    delete from public.eventos_uso where lower(coalesce(email, '')) = v_email;
    delete from public.visitor_leads where lower(coalesce(email, '')) = v_email;
  end if;
  return old;
end;
$$;
revoke all on function public.trg_expurgar_dados_usuario_orfa() from public, anon, authenticated;

create trigger on_auth_user_deleted
after delete on auth.users
for each row execute function public.trg_expurgar_dados_usuario_orfa();

alter table public.profiles enable row level security;
alter table public.subscriptions enable row level security;
alter table public.cobrancas enable row level security;
alter table public.audit_logs enable row level security;
alter table public.visitor_leads enable row level security;
alter table public.eventos_uso enable row level security;
alter table public.carteira_apostas enable row level security;
alter table public.boloes_usuarios enable row level security;
alter table public.concursos_historico enable row level security;
alter table public.sorteios_cache enable row level security;
alter table public.codigos_vip enable row level security;
alter table public.resgates_vip enable row level security;
alter table public.push_subscriptions enable row level security;
alter table public.push_weekly_usage enable row level security;
alter table public.tokens_whatsapp enable row level security;
alter table public.exclusao_solicitacoes enable row level security;
alter table public.user_telemetria_logs enable row level security;
alter table public.telemetry_errors enable row level security;

create policy profiles_read_own_or_owner on public.profiles
  for select to authenticated using (id = auth.uid() or public.is_owner());
create policy profiles_owner_manage on public.profiles
  for all to authenticated using (public.is_owner()) with check (public.is_owner());

create policy subscriptions_read_own_or_owner on public.subscriptions
  for select to authenticated using (user_id = auth.uid() or public.is_owner());
create policy cobrancas_read_own_or_owner on public.cobrancas
  for select to authenticated using (user_id = auth.uid() or public.is_owner());
create policy audit_logs_read_owner on public.audit_logs
  for select to authenticated using (public.is_owner());

create policy visitor_leads_insert on public.visitor_leads
  for insert to anon, authenticated
  with check (
    (email is not null or phone is not null)
    and (email is null or char_length(email) between 5 and 254)
    and (name is null or char_length(name) between 2 and 120)
    and (phone is null or char_length(phone) between 8 and 20)
    and (not marketing_consent or consent_at is not null)
  );

create policy eventos_uso_insert on public.eventos_uso
  for insert to anon, authenticated
  with check (char_length(evento) between 1 and 40 and coalesce(char_length(detalhe), 0) <= 80);

create policy carteira_apostas_select_own on public.carteira_apostas
  for select to authenticated using (user_id = auth.uid()::text);
create policy carteira_apostas_insert_own on public.carteira_apostas
  for insert to authenticated with check (user_id = auth.uid()::text);
create policy carteira_apostas_update_own on public.carteira_apostas
  for update to authenticated using (user_id = auth.uid()::text) with check (user_id = auth.uid()::text);
create policy carteira_apostas_delete_own on public.carteira_apostas
  for delete to authenticated using (user_id = auth.uid()::text);

create policy boloes_usuarios_manage_own on public.boloes_usuarios
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy concursos_historico_read_public on public.concursos_historico
  for select to anon, authenticated using (true);
create policy sorteios_cache_read_public on public.sorteios_cache
  for select to anon, authenticated using (true);

create policy exclusao_solicitacoes_insert on public.exclusao_solicitacoes
  for insert to anon, authenticated with check (status = 'pendente'::public.exclusao_status);
create policy exclusao_solicitacoes_owner_read on public.exclusao_solicitacoes
  for select to authenticated using (public.is_owner());
create policy exclusao_solicitacoes_owner_update on public.exclusao_solicitacoes
  for update to authenticated using (public.is_owner()) with check (public.is_owner());

create policy user_telemetria_logs_read_owner on public.user_telemetria_logs
  for select to authenticated using (public.is_owner());
create policy telemetry_errors_insert on public.telemetry_errors
  for insert to anon, authenticated
  with check (
    char_length(tipo) <= 40
    and char_length(mensagem) <= 4000
    and coalesce(char_length(stack), 0) <= 12000
    and coalesce(char_length(url), 0) <= 2048
    and coalesce(char_length(user_agent), 0) <= 1024
  );
create policy telemetry_errors_read_owner on public.telemetry_errors
  for select to authenticated using (public.is_owner());

revoke all on all tables in schema public from public, anon, authenticated;
grant usage on schema public to anon, authenticated, service_role;

grant select on public.profiles, public.subscriptions, public.cobrancas to authenticated;
grant select on public.audit_logs, public.user_telemetria_logs to authenticated;
grant select on public.telemetry_errors to authenticated;
grant insert on public.visitor_leads, public.eventos_uso, public.exclusao_solicitacoes to anon, authenticated;
grant insert on public.telemetry_errors to anon, authenticated;
grant select on public.concursos_historico, public.sorteios_cache to anon, authenticated;
grant select, insert, update, delete on public.carteira_apostas, public.boloes_usuarios to authenticated;
grant select, update on public.exclusao_solicitacoes to authenticated;
grant all on all tables in schema public to service_role;

grant usage, select on sequence public.eventos_uso_id_seq, public.telemetry_errors_id_seq to anon, authenticated;
grant usage, select on sequence public.audit_logs_id_seq to service_role;

alter default privileges in schema public revoke all on tables from anon, authenticated;
alter default privileges in schema public revoke all on sequences from anon, authenticated;
alter default privileges in schema public grant all on tables to service_role;
alter default privileges in schema public grant all on sequences to service_role;

revoke all on function public.registrar_push_subscription(text, text, text, text, jsonb) from public;
revoke all on function public.registrar_push_subscription(text, text, text, text) from public;
revoke all on function public.desativar_push_subscription(text) from public;
revoke all on function public.reservar_push_semanal(text, text, integer) from public, anon, authenticated;
grant execute on function public.registrar_push_subscription(text, text, text, text, jsonb) to anon, authenticated;
grant execute on function public.registrar_push_subscription(text, text, text, text) to anon, authenticated;
grant execute on function public.desativar_push_subscription(text) to anon, authenticated;
grant execute on function public.reservar_push_semanal(text, text, integer) to service_role;

notify pgrst, 'reload schema';
commit;