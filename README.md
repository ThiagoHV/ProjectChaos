# PROJECT CHAOS Web — versão independente

Endereço de publicação: https://project-chaos-thiagohv.vercel.app

Entrada: `public/game/index.html`; autenticação: `src/auth.js`; backend: `supabase/functions/chaos/index.ts`. Build copia os assets originais e empacota a autenticação. O motor Godot, WASM e PCK permanecem iguais aos exportados. O carregador já descompacta `index.wasm.gz` no navegador e entrega `application/wasm` ao motor. Cada usuário GitHub tem save próprio, revisão otimista, reenvio idempotente, cópia anterior e proteção contra conflitos.

## Login por GitHub

Crie um OAuth App no GitHub com callback `https://cijjkkjyhalfbijfrvds.supabase.co/auth/v1/callback`, e configure Client ID/Secret no provedor GitHub do Supabase. Habilite o provedor. Em Authentication → URL Configuration, adicione exatamente:
- `https://street2suit.vercel.app/`
- `https://project-chaos-thiagohv.vercel.app/game/index.html`

Nenhum SMTP é necessário para o login por GitHub. Não desabilite a validação de sessão do backend.

## Infraestrutura independente

Frontend estático na Vercel Hobby. API própria em Supabase Edge Functions, PostgreSQL e, quando necessário, Storage privado. Nenhuma requisição do runtime passa pelo ChatGPT Sites. Os arquivos antigos de exportação podem permanecer no histórico; os pontos de entrada ativos estão abaixo.

Projeto Supabase: `cijjkkjyhalfbijfrvds` (`thiago-apps`, região São Paulo). As chaves publicáveis identificam o projeto e não autorizam acesso a dados. Chaves de serviço ficam somente no ambiente gerenciado das Edge Functions. Nunca coloque segredos no GitHub.

## Publicação

Na Vercel, selecione este repositório, Root Directory `codigo-fonte`, comando `npm run build`, Output Directory `dist/client`. O `vercel.json` encaminha a API exclusivamente para sua função no Supabase. Use o projeto Vercel existente; não crie outra cópia.

Para reproduzir o banco em uma conta nova, execute `supabase/schema.sql` no SQL Editor de um projeto vazio; configure as funções, URLs e chave publicável para a nova conta. Publique a função pelo Supabase CLI autenticado: `supabase functions deploy chaos --project-ref SEU_PROJECT_REF --no-verify-jwt`. A verificação JWT do gateway é substituída pela autenticação explícita dentro da função, não por acesso aberto aos dados. Mudanças na função precisam ser publicadas no Supabase; um deploy de frontend na Vercel não publica automaticamente o backend.

## Gratuidade e disponibilidade

Planos gratuitos têm limites de armazenamento, tráfego, invocações e uso; não são recursos ilimitados. Supabase Free pode pausar projetos inativos. Vercel Hobby é para uso pessoal não comercial. Não habilite planos pagos, cobrança de excedentes ou trials para manter este projeto. Consulte as cotas nos painéis.

## Dados anteriores

Os bancos originais de Chaos e Street2Suit não estão acessíveis pela integração Sites desta execução (retorno projeto não encontrado). Não foi feita uma cópia verificada desses progressos. Preserve os originais e importe um backup validado caso haja dados a recuperar; nunca associe automaticamente um identificador ChatGPT à conta de outro usuário.

## Conteúdo deste repositório

Use `codigo-fonte/` para publicar e manter a versão independente. Consulte o prompt PROMPT-CHAOS-VERCEL-SEM-SITES.txt. Inventários e arquivos de exportação antigos são registros históricos, não a configuração de produção atual.
