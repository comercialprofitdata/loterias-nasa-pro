# Ficha da Google Play: LotoLab (v11 / 2.5.0 — rascunho)

## Textos (ASO Otimizado — prontos para copiar e colar no Play Console)

**Nome do app (até 30 caracteres — 28 usados):**
`LotoLab: Bolão, Conferir e Gerar` *(ou manter `LotoLab: Gerador e Loterias` — 27 caracteres)*

**Descrição curta (até 80 caracteres — 79 usados):**
`Bolão com Pix, gerador e conferência oficial: Mega, Lotofácil, Quina e mais.`

**Notas da versão v11 (`2.5.0` — rascunho para a próxima publicação):**
```text
Novidades da versão 2.5.0:
• Todos os recursos estão disponíveis gratuitamente, sem planos ou compras no aplicativo.
• Gere e salve jogos, organize bolões e confira resultados sem precisar criar uma conta.
• Conta opcional para sincronização entre dispositivos.
```

**Descrição completa:**
```text
O LotoLab reúne gerador de jogos, conferência contra resultados oficiais e organizador completo de bolões para Mega-Sena, Lotofácil, Quina, Lotomania e Dia de Sorte — tudo em uma interface limpa, rápida e transparente. Todos os recursos estão disponíveis gratuitamente, sem planos ou compras no aplicativo. Não são necessários cadastro nem conta para usar os recursos; a conta é opcional para sincronização.

Seja para montar seu volante, conferir vários bilhetes de uma só vez ou organizar o bolão da firma e da família sem planilha, o LotoLab coloca tudo na palma da mão.

O QUE VOCÊ PODE FAZER NO LOTOLAB
• 5 Loterias em um só app: Mega-Sena, Lotofácil, Quina, Lotomania (incluindo fechamento com Jogo Espelho cobrindo 00 a 99) e Dia de Sorte (com seletor e conferência do Mês da Sorte).
• Organizador de Bolão completo: monte os jogos do grupo, informe sua Chave Pix, controle quem já pagou, envie cobrança pronta para os pendentes no WhatsApp e compartilhe o rateio oficial de prêmios por cota. O app não recebe nem movimenta dinheiro.
• Conferência oficial rápida: salve seus jogos na Carteira ou cole apostas do WhatsApp e confira dezenas e prêmios com resumo consolidado.
• Mega da Virada organizada: separe seus palpites de fim de ano dos concursos regulares.
• Controle de gastos mensais: defina seu limite mensal e acompanhe o total registrado com clareza.
• Probabilidade, custo e 6 indicadores: veja o valor oficial, a chance matemática real e como suas dezenas se espalham no volante (linhas, quadrantes, pares/ímpares, primos e soma).
• Estatísticas e Mapa de Calor: consulte dezenas mais sorteadas e mais atrasadas no histórico oficial de concursos.
• Exportar para PDF e WhatsApp: imprima espelhos de volante em A4 ou envie jogos formatados com 1 toque.

TRANSPARÊNCIA E JOGO RESPONSÁVEL
Todas as combinações simples têm exatamente a mesma chance matemática de sorteio. O LotoLab não prevê resultados, não aumenta suas chances de ganhar e não garante prêmios.

Fonte dos resultados: Loterias CAIXA (loterias.caixa.gov.br). Mega-Sena, Lotofácil, Quina, Lotomania e Dia de Sorte são modalidades da Caixa Econômica Federal, sem vínculo com este aplicativo.

Este app é independente, sem vínculo com a Caixa Econômica Federal ou órgão público. Ele não vende, não intermedia nem registra apostas. Confirme sempre resultados e prêmios nos canais oficiais da CAIXA.

Uso exclusivo para maiores de 18 anos. Jogue com responsabilidade e apenas com um valor que não fará falta.
```

## Tags da Google Play (até 5)
No Google Play Console (*Crescer > Presença na loja > Configurações da loja > Gerenciar tags*):
1. `Ferramentas`
2. `Produtividade`
3. `Utilitários`
4. `Finanças pessoais`
5. `Organização` *(nunca usar tags de Cassino/Jogos de Azar)*

## Links Obrigatórios
- **Site / Landing Android + iOS:** https://loterias.pd.dev.br/baixar.html
- **Política de privacidade:** https://loterias.pd.dev.br/privacidade.html
- **Exclusão de conta:** https://loterias.pd.dev.br/excluir-conta.html
- **E-mail de suporte:** comercial.profitdata@gmail.com

## Monetização e compras
- O modelo atual é gratuito. Não criar SKUs, planos, cupons ou compras no aplicativo.
- Desde 08/12/2026 o app exibe **um único banner do Google AdSense** no fim da tela Início (`js/anuncios.js`, editor `pub-8085841865398374`, bloco `1468278612`). Anúncios automáticos ficam **desligados** no AdSense. Como o app é TWA, o banner vem do site e não exigiu AAB novo; AdMob não funciona em TWA.
- A declaração "Contém anúncios" e a Segurança dos dados (local aproximado, interações no app e IDs do dispositivo, coletados e compartilhados para publicidade) foram enviadas no envio 8 da Play Console em 08/12/2026. **Não desfazer** enquanto o banner existir.
- A remoção da cobrança no app não cancela automaticamente assinaturas antigas nem gera reembolso. Verificar contratos ativos e orientar clientes a gerenciar assinaturas Google Play na Play Store; contratos de outros provedores seguem o canal de atendimento correspondente.

## Checklist de Declarações no Console
- **Categoria:** Ferramentas ou Produtividade (sem usar "Jogos").
- **Anúncios:** Sim, contém (AdSense, desde 08/12/2026).
- **Público-alvo:** 18+ ("Restringir acesso de menores" ativado).
- **Apps do governo:** Não.
- **Jogos de azar com dinheiro real:** Não (não aceita apostas nem movimenta dinheiro).
- **Permissões na versão 2.5.0:** `POST_NOTIFICATIONS` (avisos opcionais). A configuração Android local removeu `com.android.vending.BILLING`; confirme as permissões do AAB gerado antes de enviar.
- **Versão atualmente publicada:** confirmar no Play Console. O v10 pode continuar mostrando permissões de cobrança até a publicação de um novo AAB; não trate a configuração local como uma atualização já publicada.
