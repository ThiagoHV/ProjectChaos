# PROJECT CHAOS — Web com contas

Site público; jogar requer entrada com ChatGPT. Sites fornece autenticação e banco D1. Cada registro pertence ao identificador autenticado no servidor. O cliente não escolhe o dono do save.

Campanhas (três slots), conquistas, desbloqueios, estatísticas e configurações são sincronizados nos pontos de salvamento existentes. A luta em andamento não é um checkpoint retomável. Nenhuma senha é armazenada pelo jogo.

Gravações usam revisão otimista para impedir que outra aba sobrescreva progresso recente. Falhas preservam uma cópia pendente por conta no navegador; reconexão tenta novamente. Conflitos oferecem download da cópia pendente e recarregamento explícito da nuvem. Aguarde a confirmação antes de fechar ou sair da conta.

## Desenvolvimento

- `public/game`: exportação Godot preparada e arquivos da página.
- `shell`: fontes da página e integração de salvamento.
- `game-src`: port Godot 4.5.1; Windows original permanece separado.
- `app/api/progress/route.ts`: API autenticada com limite de tamanho e revisão.
- `db/schema.ts` e `drizzle`: esquema e migrações versionadas.
- `python prepare_web.py`: prepara o export em public/game e atualiza a página.
- `node scripts/test-progress.mjs`: isolamento, autenticação, concorrência, limites e validação usando SQLite real em memória.
- `node scripts/test-cloud.mjs`: cópia pendente, reconexão e conflitos.
- `npm run build`: gera Worker e arquivos públicos.

Login local simulado é exclusivo da prévia do starter. Produção usa identidade fornecida pelo Sites. Sem importação automática de saves locais antigos: isso evita misturar campanhas de pessoas diferentes em computadores compartilhados.


## Segurança e persistência (revisão de 06/11/2026)

A identidade vem exclusivamente do login validado pela hospedagem. X-Chaos-Account apenas confirma que a aba ainda pertence à mesma conta; não autentica ninguém nem seleciona o proprietário do registro. Toda consulta e atualização usa a identidade autenticada em SQL parametrizado.

Novas proteções: prevenção de troca de conta entre abas, trava de partida duplicada no mesmo navegador quando Web Locks está disponível, envio idempotente para respostas perdidas, limites de corpo/profundidade/tamanho, rejeição de propriedades perigosas, validação de campanhas, prevenção de envios de outra origem e cabeçalhos de segurança. A versão anterior do save permanece em previous_payload para recuperação administrativa; não há interface pública de restauração dessa versão.

Testes executados: 120 casos adversariais na API, testes adicionais de SQL parametrizado, concorrência e repetição; simulação de falha de conexão, sessão vencida e troca de conta; 13 testes HTTP pela prévia real; compilação TypeScript; jogo e salvamento no navegador; bloqueio de aba duplicada; tutorial com 11 exercícios repetidos duas vezes e comparação de cada passo (1062 passos em cada execução, resultado true).

Limites da verificação: contas fictícias são utilizadas nos testes. O fluxo autenticado com duas contas reais em produção ainda depende da participação dos titulares. Sondagens automáticas anônimas na produção retornaram 403 da borda (1010), portanto não comprovaram o comportamento da API de produção. O tutorial automatizado concluiu com código 0, mas Godot registrou recursos ainda referenciados ao encerrar esse teste; isso não interrompeu a partida. Nenhum teste demonstra ausência absoluta de falhas. Como o combate roda no cliente, isso não constitui um sistema anti-cheat contra alterações do próprio save.

Cabeçalhos de arquivos estáticos seguem o mecanismo documentado em https://developers.cloudflare.com/workers/static-assets/headers/ . Não modificar cabeçalhos de identidade fora da infraestrutura de autenticação confiável.

Auditoria de dependências: npm audit --omit=dev retornou zero vulnerabilidades conhecidas após atualizar Next para 16.4.5, Zod para 4.6.7, sharp para 0.35.5 e dependências indiretas corrigidas. Esse resultado cobre o catálogo consultado e as dependências de produção, não uma garantia de segurança absoluta.
