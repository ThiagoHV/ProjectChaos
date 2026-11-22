from pathlib import Path
import gzip,json,re,shutil
root=Path(__file__).resolve().parent
dist=root/'public/game'
generated=(dist/'index.html').read_text(encoding='utf-8')
match=re.search(r'const GODOT_CONFIG = (\{.*?\});',generated)
if match:
    (dist/'web-config.js').write_text('const CHAOS_CONFIG = '+match[1]+';\n',encoding='utf-8')
assert (dist/'web-config.js').exists()
wasm=dist/'index.wasm'
if wasm.exists():
    raw=wasm.read_bytes()
    (dist/'index.wasm.gz').write_bytes(gzip.compress(raw,compresslevel=9,mtime=0))
    assert gzip.decompress((dist/'index.wasm.gz').read_bytes())==raw
    wasm.unlink()
for item in (root/'shell').iterdir(): shutil.copy2(item,dist/item.name)
for name in ['LICENSE-GODOT.txt','THIRD-PARTY-NOTICES.txt']:
    shutil.copy2(root/'game-src'/name,dist/name)
(dist/'credits.html').write_text('''<!doctype html><html lang="pt-BR"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Créditos — PROJECT CHAOS</title><link rel="stylesheet" href="page.css"><main class="welcome"><h1>PROJECT CHAOS</h1><p>Domine o impossível · Edição Web 0.10</p><p>Jogo de ação geométrico com áudio sintetizado original. Desenvolvido com Godot 4.5.1.</p><p><a href="LICENSE-GODOT.txt">Licença Godot</a> · <a href="THIRD-PARTY-NOTICES.txt">Licenças de componentes</a></p><p>Progresso vinculado à sua conta ChatGPT, salvo na nuvem nos pontos de salvamento.</p><a href="./">← Voltar ao jogo</a></main></html>''',encoding='utf-8')
assert all(p.stat().st_size<25*1024*1024 for p in dist.iterdir() if p.is_file())
print(json.dumps({p.name:p.stat().st_size for p in dist.iterdir() if p.is_file()},indent=2))
