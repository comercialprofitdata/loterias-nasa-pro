#!/usr/bin/env node
// Gera o pacote de uma semana de Instagram: imagens 1080x1350 + legendas prontas.
// Uso: node scripts/gerar-semana-instagram.mjs <pasta com playwright-core> <arquivo da semana .json>
// Saída: marketing/instagram/semanas/<nome da semana>/
import { createRequire } from 'node:module';
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join, basename } from 'node:path';

const require = createRequire(join(process.argv[2], 'x.js'));
const { chromium } = require('playwright-core');
const semana = JSON.parse(readFileSync(process.argv[3], 'utf8'));
const pasta = join('marketing/instagram/semanas', basename(process.argv[3], '.json'));
mkdirSync(pasta, { recursive: true });

const logo = readFileSync('marketing/logo.svg', 'utf8');
const cores = { Gastos: '#F59E0B', Chances: '#10B981', 'Bolão': '#38BDF8', Consciência: '#A855F7', App: '#22D3EE' };
const navegador = await chromium.launch({ executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe' });

const legendas = [];
for (const [i, post] of semana.posts.entries()) {
  const nome = `${String(i + 1).padStart(2, '0')}-${post.dia.replace(/\W+/g, '-').toLowerCase()}`;
  const pagina = await navegador.newPage({ viewport: { width: 1080, height: 1350 } });
  await pagina.setContent(`<!DOCTYPE html><meta charset="utf-8"><body style="margin:0;width:1080px;height:1350px;overflow:hidden;font-family:Inter,Segoe UI,Arial,sans-serif;background:#0B1220;color:#F1F5F9">
    <div style="height:100%;box-sizing:border-box;padding:88px;display:flex;flex-direction:column;justify-content:space-between">
      <div style="display:flex;align-items:center;gap:20px"><div style="width:72px;height:72px;flex:none"><style>svg{width:100%;height:100%}</style>${logo}</div><b style="font-size:36px">LotoLab</b></div>
      <div style="display:flex;flex-direction:column;gap:36px">
        <div style="font-size:30px;font-weight:800;color:${cores[post.tema] || '#38BDF8'}">${post.tema.toUpperCase()}</div>
        <div style="font-size:88px;font-weight:800;line-height:1.08">${post.titulo}</div>
        <div style="font-size:44px;line-height:1.35;color:#CBD5E1">${post.texto}</div>
      </div>
      <div style="font-size:26px;color:#A3B1C6">Não prevê resultados nem garante prêmios • App independente, sem vínculo com a Caixa • +18</div>
    </div></body>`);
  await pagina.screenshot({ path: join(pasta, `${nome}.png`) });
  await pagina.close();
  legendas.push(`=== ${nome}.png — postar ${post.dia} às ${post.hora} ===\n\n${post.legenda}\n\n${post.hashtags.map((h) => '#' + h).join(' ')}\n`);
}
await navegador.close();
writeFileSync(join(pasta, 'LEGENDAS.txt'), '\uFEFF' + legendas.join('\n'));
console.log('Pronto:', pasta);
