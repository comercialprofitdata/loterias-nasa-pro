# LotoLab

Aplicação web progressiva (PWA) autossuficiente para análise combinatória, telemetria estatística aeroespacial, gestão de carteira e rateio de bolões para Mega-Sena e Lotofácil.

## Produto e configuração

O aplicativo oferece gratuitamente seus recursos de geração, análise, carteira e bolões. O cadastro é opcional e serve para sincronizar dados entre aparelhos; sem conta, a carteira fica neste aparelho. A interface usa linguagem de telemetria e engenharia de missão; o projeto não declara vínculo oficial com a CAIXA. O código é distribuído sob a licença MIT disponível em `LICENSE`.

Antes de habilitar cadastro e coleta opcional de contatos, execute `supabase/schema.sql` no SQL Editor do Supabase. Ele cria a tabela protegida `visitor_leads`; mensagens de marketing só podem ser enviadas com consentimento registrado.

Preencha `supportEmail` e `supportPhone` em `supabase/config.js` somente com os canais comerciais públicos. Chaves secretas e credenciais de gateway devem ficar nas variáveis de ambiente das Edge Functions.

## 🎯 Publicação no GitHub Pages

Este repositório publica o site pela workflow do GitHub Actions quando há push
na branch `main`. Acompanhe **Actions → Deploy Meu Volante PRO to GitHub Pages**
para confirmar o resultado do deploy.

URL de produção: `https://loterias.pd.dev.br/`

## 📲 Como Usar no Celular como App Nativo
- Abra o link gerado no Safari (iPhone) ou Chrome (Android).
- Toque em **Compartilhar / Opções** ➔ **Adicionar à Tela de Início**.
- O app abrirá em tela cheia com alta performance.
