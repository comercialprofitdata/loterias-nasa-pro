# Backend — status e orientacao

Este arquivo substitui as instrucoes antigas de instalacao. Os comandos e URLs da versao anterior apontavam para o projeto compartilhado ProfitData/DREASY e incluíam configuracoes de cobranca que nao correspondem ao app atual. **Nao execute os comandos antigos nem os scripts SQL historicos.**

## Estado atual

- O schema do LotoLab foi aplicado ao projeto separado `nphtzdepmvsqcryomnfu`.
- A carga inicial seletiva e uma sincronizacao de atualizacao copiaram contas Auth e dados LotoLab, preservando IDs e hashes de senha. Os dados DREASY e de tenants foram excluidos.
- As contas existentes nao precisam ser recriadas. Como as sessoes antigas nao foram copiadas, usuarios podem precisar autenticar novamente com a conta existente.
- O app ainda aponta para `kwiagspkzrnculrvtrmp`. **Nao troque `supabase/config.js` ainda.**
- O projeto antigo continua necessario para a operacao atual e para DREASY; mantenha-o ativo para rollback.
- A migracao foi feita sem Docker.

## Proximas etapas antes do cutover

1. Fazer a sincronizacao final enquanto o projeto antigo ainda e a origem ativa.
2. Validar o login de uma conta existente no projeto novo e conferir perfil, carteira, assinatura e exclusao de conta.
3. Configurar OAuth Google, Edge Functions, secrets e agendamentos necessarios no projeto novo.
4. Verificar no app as funcoes que dependem do backend novo e preparar rollback.
5. So entao trocar `supabase/config.js` e testar uma publicacao gradual.

O Google Play deve continuar na ficha existente e no mesmo package Android. Consulte [supabase/README.md](./supabase/README.md) e [PLAY_STORE_READINESS.md](./PLAY_STORE_READINESS.md) para o estado detalhado. Nao crie uma nova ficha nem solicite que usuarios facam cadastro novamente.
