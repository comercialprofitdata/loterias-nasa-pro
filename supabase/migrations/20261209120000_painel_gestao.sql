-- Painel de gestão do dono: funil, tendência, retenção e falhas de cadastro.
-- Só leitura sobre eventos_uso; recusa quem não é o dono.
create or replace function public.painel_gestao()
returns json
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  agora timestamptz := now();
begin
  if not public.is_owner() then
    raise exception 'acesso negado' using errcode = '42501';
  end if;

  return json_build_object(
    'cadastros', (
      select json_build_object(
        'atual', count(*) filter (where created_at > agora - interval '7 days'),
        'anterior', count(*) filter (where created_at between agora - interval '14 days' and agora - interval '7 days')
      )
      from public.visitor_leads
     where coalesce(source, '') <> 'teste_instalacao'
    ),
    'avisos', (select count(*) from public.push_subscriptions where ativo),
    'semana', (
      select json_build_object(
        'ativos',     count(distinct aparelho) filter (where criado_em > agora - interval '7 days'),
        'ativos_ant', count(distinct aparelho) filter (where criado_em <= agora - interval '7 days'),
        'geraram',     count(distinct aparelho) filter (where evento = 'gerou_jogo' and criado_em > agora - interval '7 days'),
        'geraram_ant', count(distinct aparelho) filter (where evento = 'gerou_jogo' and criado_em <= agora - interval '7 days'),
        'salvaram',     count(distinct aparelho) filter (where evento = 'salvou_jogo' and criado_em > agora - interval '7 days'),
        'salvaram_ant', count(distinct aparelho) filter (where evento = 'salvou_jogo' and criado_em <= agora - interval '7 days'),
        'conferiram',     count(distinct aparelho) filter (where evento = 'conferiu_jogos' and criado_em > agora - interval '7 days'),
        'conferiram_ant', count(distinct aparelho) filter (where evento = 'conferiu_jogos' and criado_em <= agora - interval '7 days')
      )
      from public.eventos_uso
      where criado_em > agora - interval '14 days'
    ),
    'dias', (
      select coalesce(json_agg(d order by d.dia), '[]'::json)
      from (
        select (criado_em at time zone 'America/Sao_Paulo')::date as dia,
               count(distinct aparelho) as ativos,
               count(distinct aparelho) filter (where evento = 'salvou_jogo') as salvaram
          from public.eventos_uso
         where criado_em > agora - interval '30 days'
         group by 1
      ) d
    ),
    'retencao', (
      with primeiros as (
        select aparelho, min(criado_em) as primeiro
          from public.eventos_uso
         group by aparelho
      ), coorte as (
        select aparelho from primeiros
         where primeiro between agora - interval '14 days' and agora - interval '7 days'
      )
      select json_build_object(
        'novos', (select count(*) from coorte),
        'voltaram', (select count(distinct e.aparelho)
                       from public.eventos_uso e join coorte c using (aparelho)
                      where e.criado_em > agora - interval '7 days')
      )
    ),
    'falhas_cadastro', (
      select coalesce(json_agg(f order by f.vezes desc), '[]'::json)
      from (
        select coalesce(nullif(detalhe, ''), 'sem motivo') as motivo, count(*) as vezes
          from public.eventos_uso
         where evento in ('cadastro_falhou', 'cadastro_limite_email')
           and criado_em > agora - interval '30 days'
         group by 1
         limit 10
      ) f
    )
  );
end;
$$;
revoke all on function public.painel_gestao() from public, anon;
grant execute on function public.painel_gestao() to authenticated;
