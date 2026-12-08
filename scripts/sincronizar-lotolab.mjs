#!/usr/bin/env node
// Sincroniza as contas e os dados do LotoLab do projeto Supabase antigo
// (ProfitData) para o projeto novo (LotoLab).
//
// Uso (PowerShell):
//   node scripts/sincronizar-lotolab.mjs            -> só compara (não grava nada)
//   node scripts/sincronizar-lotolab.mjs --aplicar  -> copia o que falta/mudou
//
// A chave vem de SUPABASE_ACCESS_TOKEN (variável do usuário no Windows).
//
// Regras:
// - Só copia tabelas do LotoLab. Tabelas dreasy_*, tenants e equipe ficam fora.
// - Faz upsert pela chave primária: insere o que é novo e atualiza o que mudou.
// - Nunca apaga nada no projeto novo. Contas excluídas na origem são só listadas.
// - Preserva IDs e hashes de senha, então ninguém precisa se cadastrar de novo.

import { execSync } from 'node:child_process';

const ORIGEM = 'kwiagspkzrnculrvtrmp';
const DESTINO = 'nphtzdepmvsqcryomnfu';
const API = 'https://api.supabase.com/v1';
const APLICAR = process.argv.includes('--aplicar');

// Ordem importa: contas primeiro, depois o que depende delas.
const TABELAS = [
  'auth.users',
  'auth.identities',
  'public.profiles',
  'public.subscriptions',
  'public.cobrancas',
  'public.carteira_apostas',
  'public.codigos_vip',
  'public.resgates_vip',
  'public.visitor_leads',
  'public.eventos_uso',
  'public.user_telemetria_logs',
  'public.telemetry_errors',
  'public.exclusao_solicitacoes',
];

function lerToken() {
  let token = process.env.SUPABASE_ACCESS_TOKEN || '';
  if (!token.startsWith('sbp_') && process.platform === 'win32') {
    token = execSync(
      `powershell -NoProfile -Command "[Environment]::GetEnvironmentVariable('SUPABASE_ACCESS_TOKEN','User')"`,
      { encoding: 'utf8' },
    ).trim();
  }
  if (!token.startsWith('sbp_')) {
    console.error('ERRO: SUPABASE_ACCESS_TOKEN ausente ou inválido.');
    process.exit(1);
  }
  return token;
}

const TOKEN = lerToken();

async function sql(projeto, query, { somenteLeitura = false } = {}) {
  const caminho = somenteLeitura ? 'database/query/read-only' : 'database/query';
  const resposta = await fetch(`${API}/projects/${projeto}/${caminho}`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${TOKEN}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ query }),
  });
  const texto = await resposta.text();
  if (!resposta.ok) throw new Error(`${projeto}: HTTP ${resposta.status} ${texto.slice(0, 400)}`);
  return JSON.parse(texto);
}

function dolar(texto) {
  let marca = 'j';
  while (texto.includes(`$${marca}$`)) marca += 'x';
  return `$${marca}$${texto}$${marca}$`;
}

async function linhasDaOrigem(tabela) {
  const [r] = await sql(
    ORIGEM,
    `select coalesce(json_agg(t), '[]'::json) as linhas from ${tabela} t`,
    { somenteLeitura: true },
  );
  return r.linhas;
}

async function idsDoDestino(tabela) {
  const [r] = await sql(
    DESTINO,
    `select count(*)::int as n from ${tabela}`,
    { somenteLeitura: true },
  );
  return r.n;
}

// Monta e executa no destino um upsert dinâmico: usa só colunas que existem
// nos dois lados, ignora colunas geradas e resolve conflito pela chave primária.
function upsertSql(tabela, linhas) {
  const [esquema, nome] = tabela.split('.');
  return `
do $sync$
declare
  dados json := ${dolar(JSON.stringify(linhas))}::json;
  chaves text[];
  cols text;
  sets text;
  pk text;
begin
  select array_agg(distinct k) into chaves
  from json_array_elements(dados) e, json_object_keys(e) k;
  if chaves is null then return; end if;

  select string_agg(quote_ident(a.attname), ',' order by a.attnum),
         string_agg(format('%1$I = excluded.%1$I', a.attname), ',' order by a.attnum)
           filter (where a.attidentity <> 'a')
    into cols, sets
  from pg_attribute a
  where a.attrelid = '${esquema}.${nome}'::regclass
    and a.attnum > 0 and not a.attisdropped
    and a.attgenerated = ''
    and a.attname = any(chaves);

  select string_agg(quote_ident(a.attname), ',')
    into pk
  from pg_index i
  join pg_attribute a on a.attrelid = i.indrelid and a.attnum = any(i.indkey)
  where i.indrelid = '${esquema}.${nome}'::regclass and i.indisprimary;

  if pk is null then
    raise exception 'tabela % sem chave primária', '${tabela}';
  end if;

  -- OVERRIDING SYSTEM VALUE mantém o id original em colunas de numeração
  -- automática; sem isso o banco cria ids novos e duplica as linhas.
  execute format(
    'insert into %s (%s) overriding system value select %s from json_populate_recordset(null::%s, $1) on conflict (%s) do update set %s',
    '${tabela}', cols, cols, '${tabela}', pk, sets
  ) using dados;

  -- Acerta o contador da numeração automática para depois do maior id.
  for pk in
    select a.attname from pg_attribute a
    where a.attrelid = '${esquema}.${nome}'::regclass and a.attidentity <> ''
  loop
    execute format('select setval(pg_get_serial_sequence(%L, %L), greatest((select coalesce(max(%I), 0) from %s), 1))',
                   '${tabela}', pk, pk, '${tabela}');
  end loop;
end
$sync$;`;
}

async function main() {
  console.log(APLICAR ? '\n== SINCRONIZANDO (gravando no projeto novo) ==\n' : '\n== SÓ COMPARANDO (nada será gravado) ==\n');
  let falhas = 0;

  for (const tabela of TABELAS) {
    const linhas = await linhasDaOrigem(tabela);
    const antes = await idsDoDestino(tabela);
    let depois = antes;
    if (APLICAR && linhas.length) {
      try {
        await sql(DESTINO, upsertSql(tabela, linhas));
        depois = await idsDoDestino(tabela);
      } catch (erro) {
        falhas++;
        console.log(`  ERRO em ${tabela}: ${erro.message}`);
        continue;
      }
    }
    const status = linhas.length === depois ? 'ok' : linhas.length > depois ? 'FALTA' : 'novo tem mais';
    console.log(`${tabela.padEnd(30)} antigo=${String(linhas.length).padStart(6)}  novo=${String(depois).padStart(6)}  ${status}`);
  }

  // Confere senhas: hash igual para cada conta.
  const hashes = async (p) => {
    const [r] = await sql(p, `select coalesce(json_object_agg(id, md5(coalesce(encrypted_password,''))), '{}'::json) as h from auth.users`, { somenteLeitura: true });
    return r.h;
  };
  const [ha, hn] = await Promise.all([hashes(ORIGEM), hashes(DESTINO)]);
  const faltando = Object.keys(ha).filter((id) => !(id in hn));
  const diferentes = Object.keys(ha).filter((id) => id in hn && ha[id] !== hn[id]);
  const soNoNovo = Object.keys(hn).filter((id) => !(id in ha));
  console.log(`\nContas: ${Object.keys(ha).length} no antigo, faltando no novo: ${faltando.length}, senha diferente: ${diferentes.length}, só no novo (excluídas na origem): ${soNoNovo.length}`);

  if (falhas) process.exit(1);
}

main().catch((erro) => {
  console.error('ERRO:', erro.message);
  process.exit(1);
});
