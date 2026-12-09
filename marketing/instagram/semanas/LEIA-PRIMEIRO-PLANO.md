# Plano do Instagram do LotoLab

## Toda semana (10 minutos)
1. Abra a pasta da semana, por exemplo `2026-12-14`.
2. Entre em **business.facebook.com** (Meta Business Suite), clique em **Criar publicação** e escolha só o Instagram.
3. Suba a imagem `01-...png` e cole a legenda dela, que está em `LEGENDAS.txt`.
4. Clique na setinha ao lado de **Publicar**, escolha **Programar** e use o dia e a hora indicados no `LEGENDAS.txt`.
5. Repita para as outras imagens. A semana fica agendada.

Para receber a próxima semana pronta, peça ao Claude: **"monta a semana do Instagram"**.

## Ritmo
- **4 posts por semana:** segunda, quarta, sexta e domingo.
- **Mistura dos temas:** gastos, chances reais, bolão e jogo responsável. Nenhum fala em ganhar.
- **Stories (opcional, grátis):** no dia de sorteio da Mega (terça, quinta e sábado), um story com "Resultado sai às 21h, confira seu jogo no app" e o link.

## Regras para não levar aviso
- Sem sorteio, brinde ou "mande no Direct".
- **Nunca** clicar em "Impulsionar".
- No título, nunca usar: ganhar, ganhador, milionário, acertar.
- Prêmio só como informação da Caixa, sem exclamação.
- Toda legenda termina com "App independente, sem vínculo com a Caixa. +18".

As regras completas estão em `marketing/plano-marca-e-instagram.md`.

## Próximas etapas (opcionais)
### Números do Instagram no Painel do dono
É preciso ter:
- um perfil **comercial** no Instagram (Configurações > Tipo de conta);
- uma **página do Facebook** ligada ao perfil;
- um app em **developers.facebook.com**, que gera a chave de acesso.

Com isso, o painel mostra seguidores, alcance e os melhores posts, e dá para postar a partir do nosso sistema. Tempo: uns 20 minutos com o Claude guiando.

### Ganhos do AdSense no Painel do dono
Só depois que o Google aprovar o site. Nesse dia, você autoriza o acesso do LotoLab ao AdSense com a conta Google (uma tela de "Permitir") e o painel passa a mostrar os ganhos do dia e do mês.

## Gerar as imagens de novo (técnico)
`node scripts/gerar-semana-instagram.mjs <pasta com playwright-core> marketing/instagram/semanas/2026-12-14.json`
