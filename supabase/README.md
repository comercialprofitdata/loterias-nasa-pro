# Supabase do LotoLab

## Projetos e seguranca

- Projeto LotoLab: `nphtzdepmvsqcryomnfu`, em Sao Paulo.
- Projeto existente ProfitData/DREASY: `kwiagspkzrnculrvtrmp`. Desde 08/12/2026 serve so ao DREASY e como rollback do LotoLab.
- A CLI local esta vinculada ao projeto LotoLab. Confirme `supabase/.temp/project-ref` antes de qualquer comando remoto.
- `config.js` aponta para o LotoLab desde o cutover de 08/12/2026 (ver `BACKEND_SETUP.md`).
- Nunca coloque `service_role` ou credenciais de banco no navegador, no Git ou em arquivos publicos.
- A separacao foi feita sem Docker.

## Schema

`migrations/` e a fonte versionada do schema do LotoLab. O baseline `migrations/20261207202027_lotolab_initial_schema.sql` foi aplicado somente ao projeto LotoLab. A verificacao confirmou 18 tabelas publicas com RLS habilitado.

Para inspecionar mudancas pendentes sem aplicá-las:

```powershell
npx --yes supabase@latest db push --linked --dry-run
```

So aplique migrations depois de confirmar que o projeto vinculado e `nphtzdepmvsqcryomnfu`:

```powershell
npx --yes supabase@latest db push --linked
```

Os arquivos `schema.sql`, `schema-profitdata-completo.sql`, `RODAR-NO-SUPABASE.sql`, `fechamento-seguranca.sql` e demais scripts `RODAR-*.sql` sao historicos. Nao os execute em lote nem os trate como migrations do novo projeto.

## Contas e dados migrados

Foi feita uma carga inicial seletiva do projeto antigo para o novo, seguida de uma sincronizacao de atualizacao. Foram copiados somente dados das tabelas LotoLab: Auth users e identities, profiles, carteira, subscriptions, cobrancas, leads, eventos de uso, codigos e resgates VIP, telemetria e solicitacoes de exclusao. Tabelas `dreasy_*`, tenants e equipe nao foram copiadas.

Na ultima verificacao, os dois projetos tinham 52 usuarios, identities e profiles; os hashes de senha dos 52 usuarios e os IDs das identities conferiam. Tambem conferiam 144 apostas, 1 assinatura, 2 cobrancas, 52 leads, 5.693 eventos de uso, 1 codigo VIP, 18 resgates, 47 registros de telemetria e 1 solicitacao de exclusao. Esses numeros sao um snapshot: o projeto antigo continua recebendo atividade e pode avancar.

As contas existentes foram preservadas; nao e necessario recadastrar. As sessoes e refresh tokens antigos nao foram copiados, entao pode ser necessario entrar novamente uma vez com a conta e senha existentes. Nao prometa continuidade da sessao antes de validar o login no projeto novo.

Uma referencia de usuario na carteira nao corresponde a nenhum Auth user ja na origem. Ela foi mantida sem associacao artificial; investigar essa linha antes do cutover.

**Cutover feito em 08/12/2026:** a sincronizacao final foi feita com `node scripts/sincronizar-lotolab.mjs --aplicar` (sem `--aplicar` ele so compara). O script faz upsert pela chave primaria, preserva ids de colunas `identity` e nunca apaga no destino. Nao rode mais a sincronizacao depois do cutover: o LotoLab agora e a origem e o script sobrescreveria dados novos com os antigos. Mantenha o projeto antigo ativo para rollback e para DREASY.

## Google Play

A mudanca de Supabase nao exige criar outro app ou outra ficha na Play Store. Preserve a ficha e o package Android existentes (`br.dev.pd.meuvolante`), bem como a chave de assinatura/configuracao Play App Signing. Confira os detalhes em `PLAY_STORE_READINESS.md` antes de gerar e publicar uma atualizacao.
