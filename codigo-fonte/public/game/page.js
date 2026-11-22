'use strict';
(() => {
  const start = document.querySelector('#start');
  const status = document.querySelector('#status');
  const progress = document.querySelector('#progress');
  const canvas = document.querySelector('#canvas');
  const stage = document.querySelector('#stage');
  const welcome = document.querySelector('#welcome');
  const fullscreen = document.querySelector('#fullscreen');
  const diagnostic = document.querySelector('#diagnostic');
  const local = ['localhost', '127.0.0.1'].includes(location.hostname);
  const qa = local && new URLSearchParams(location.search).get('qa');
  if (qa) { diagnostic.hidden = false; document.body.classList.add('local-qa'); }
  let finished = false;
  function log(...values) {
    const message = values.join(' ');
    console.log(message);
    if (qa) diagnostic.textContent = (diagnostic.textContent + message + '\n').slice(-24000);
  }
  // Only the WASM request is redirected. The engine stays unmodified; gzip
  // reduces the initial transfer and keeps each hosted asset below 25 MiB.
  const originalFetch = window.fetch.bind(window);
  window.fetch = async function(input, init) {
    const url = new URL(input instanceof Request ? input.url : String(input), location.href);
    const wasm = new URL('index.wasm', location.href);
    if (url.href !== wasm.href) return originalFetch(input, init);
    const response = await originalFetch(new URL('index.wasm.gz', location.href), init);
    if (!response.ok) throw new Error('Não foi possível carregar o jogo. Verifique sua conexão e tente novamente.');
    // Some hosts transparently decode .gz responses; inspect the actual bytes.
    const bytes = new Uint8Array(await response.arrayBuffer());
    const compressed = bytes[0] === 0x1f && bytes[1] === 0x8b;
    const body = compressed ? new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip')) : bytes;
    return new Response(body, {
      status: 200,
      headers: { 'Content-Type': 'application/wasm', 'Content-Length': String(CHAOS_CONFIG.fileSizes['index.wasm']) }
    });
  };
  function fail(error) {
    console.error(error);
    document.body.classList.add('error');
    document.body.classList.remove('playing');
    welcome.hidden = false; stage.hidden = true; fullscreen.hidden = true;
    progress.hidden = true;
    status.textContent = 'Não foi possível iniciar. ' + (error?.message || String(error)) + ' Tente um navegador atualizado com aceleração gráfica disponível.';
    start.disabled = false; start.textContent = 'Tentar novamente'; finished = true;
  }
  canvas.addEventListener('contextmenu', event => event.preventDefault());
  fullscreen.addEventListener('click', async () => {
    try {
      if (document.fullscreenElement) await document.exitFullscreen();
      else await document.body.requestFullscreen();
      canvas.focus();
    } catch (error) { log('Tela cheia indisponível:', error.message); }
  });
  document.addEventListener('fullscreenchange', () => {
    fullscreen.textContent = document.fullscreenElement ? 'Sair da tela cheia ↙' : 'Tela cheia ↗';
  });
  start.addEventListener('click', async () => {
    if (finished) { location.reload(); return; }
    start.disabled = true; start.textContent = 'Carregando…';
    status.textContent = 'Preparando a Grid. O primeiro acesso pode levar alguns instantes.';
    progress.hidden = false;
    try {
      const missing = Engine.getMissingFeatures({ threads: false });
      if (missing.length) throw new Error('Seu navegador não oferece os recursos gráficos necessários: ' + missing.join(', ') + '.');
      if (!('DecompressionStream' in window)) throw new Error('Atualize o navegador para carregar esta versão.');
      const args = qa === 'tutorial' ? ['--', '--tutorial-replay'] : [];
      const engine = new Engine({ ...CHAOS_CONFIG, canvas, args,
        onPrint: log,
        onPrintError: (...messages) => { console.error(...messages); if (qa) log(...messages); },
        onProgress: (current, total) => {
          if (total > 0) progress.value = Math.min(100, current * 100 / total);
          else progress.removeAttribute('value');
        },
        onExit: code => {
          finished = true;
          document.body.classList.remove('playing');
          welcome.hidden = false; stage.hidden = true; fullscreen.hidden = true; progress.hidden = true;
          status.textContent = code === 0 ? 'Jogo encerrado. Confira abaixo a confirmação de salvamento na nuvem.' : 'O jogo foi interrompido. Você pode tentar novamente.';
          start.disabled = false; start.textContent = 'Jogar novamente';
          log('CHAOS_WEB_EXIT', code);
        }
      });
      await engine.startGame();
      if (!finished) {
        welcome.hidden = true; stage.hidden = false; fullscreen.hidden = false;
        document.body.classList.add('playing'); canvas.focus();
        log('CHAOS_WEB_STARTED');
      }
    } catch (error) { fail(error); }
  });
})();
