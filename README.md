# Project Chaos

Versão web do jogo **PROJECT CHAOS** (Godot) com salvamento de progresso em nuvem.

- **Site:** https://project-chaos-thiagohv.vercel.app
- **Build na Vercel:** Root Directory `codigo-fonte`, comando `npm run build`, Output `dist/client`
- **Jogo web compilado:** `codigo-fonte/public/game/` + autenticação em `codigo-fonte/src/auth.js`
- **Código-fonte Godot:** `codigo-fonte/game-src/` (com `prepare_web.py` e `shell/` para reexportação web)
- **Backend:** Supabase Edge Function `chaos` em `codigo-fonte/supabase/functions/chaos/`

## Build e testes locais
```bash
cd codigo-fonte
npm install
npm run build
npm test
```
