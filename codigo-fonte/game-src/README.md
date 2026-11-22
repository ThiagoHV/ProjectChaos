# PROJECT CHAOS: DOMINE O IMPOSSÍVEL

**Versão candidata jogável 0.10 — Windows 64 bits / Godot 4.5.1.**

Quatro capítulos, quinze bosses, 180 ataques, doze armas, oito especiais, dezesseis passivas e sessenta conquistas. A 0.10 corrige avisos de câmera/zoom, completa dicas e reinicialização do tutorial, reduz trabalho de desenho e acrescenta execução dos onze exercícios por comandos, trinta reinícios renderizados e medição real de memória. Sistemas, saves e versões anteriores preservados. Consulte `STATUS.md` para evidência e pendências.

## Começar a jogar

Abra `ProjectChaos.exe` na pasta `PROJECT_CHAOS_Windows_0.10`. Não precisa instalar Godot.

Se houver problema gráfico ou ao fechar, a pasta Windows contém `Iniciar modo alternativo.cmd`, testado nesta máquina. Ele usa outro caminho gráfico e preserva o mesmo jogo e saves. Há uma falha intermitente conhecida no encerramento pelo OpenGL nativo; a alternativa não é apresentada como correção dessa causa. Veja `documentation/VALIDACAO-0.10.md`.

1. **Jogar → Tutorial interativo** para aprender em onze exercícios. Pode começar por qualquer exercício.
2. **Jogar → Nova campanha / Slots → Criar campanha** para iniciar a campanha.
3. Escolha a dificuldade; Casual é uma boa primeira experiência.
4. Derrote os Arquitetos, recupere núcleos e use fragmentos no Laboratório de NEX.

Treinamento e desafios personalizados não dão recompensas de campanha. No treinamento, a invulnerabilidade é opcional; a pausa permite encerrar e consultar o desempenho.

## Controles padrão

| Ação | Teclado / mouse | Gamepad |
|---|---|---|
| Mover | WASD | Analógico esquerdo |
| Mirar | Mouse; setas no perfil Somente teclado | Analógico direito |
| Atirar | Mouse esquerdo ou J | RT / R2 |
| Especial | Segurar e soltar mouse direito | Segurar e soltar LT / L2 |
| Pular | Espaço | A / × |
| Dash | Shift | B / ○ |
| Parry | E | X / □ |
| Ruptura | Q | Y / △ |
| Pausar | Esc | Start / Options |
| Reiniciar | R, com confirmação configurável | Remapeável |
| Informações da build | Segurar Tab | Segurar Back / Share |
| Acionar botão em foco | F | Confirmar |

Dois atalhos de teclado/mouse e uma entrada de gamepad por ação, incluindo gatilhos. Eixos, inversão de mira, zonas mortas, resposta e vibração ficam em Configurações → Dispositivos. Gamepad ainda não foi validado fisicamente. Escape e Enter mantêm navegação de menus.

## Ler o combate

- NEX é o quadrado ciano; sua hitbox é menor que a forma visível.
- Dash: duas cargas por padrão, 0,16 s de deslocamento, 0,12 s de proteção inicial e recarga de 1,2 s. Melhorias podem alterar esses valores.
- Projéteis com `+` aceitam parry na janela de 0,15 s; na paleta padrão são dourados. Três parries atordoam o boss brevemente.
- Passar rente a um tiro durante a proteção do dash e se afastar concede Perfect Dodge, uma vez por projétil.
- Ruptura com barra em 100 limpa projéteis, causa dano e protege brevemente. Interrompe emissões comuns, preserva fases e sequências finais, e não cancela lasers.
- Segure e solte o especial: a carga altera seu dano ou duração, dependendo do equipamento.
- Fases híbridas alternam plataforma e movimento livre com aviso. SHIFT também inverte a gravidade.
- PRISM reflete lasers em espelhos; TEMPO pode reverter projéteis; ECLIPSE possui dois núcleos antes da fusão.

## Modos e coleção

Campanha, seleção, Rush por capítulo/completo/aleatório ou lista personalizada de até vinte confrontos, Infinito, treinamento e batalha personalizada. No Infinito, cada décima onda exige derrotar TRUE CHAOS; nas demais, sobreviva à duração da onda. Há melhoria a cada cinco ondas. Estrutura concede até +60 HP temporários; no teto ou em ???, concede dash extra apenas na próxima onda.

Desafios permitem fases, ataques, recursos, vida, velocidade, dano, densidade, frequência, gravidade, arena e modificadores. Cinco presets salvam as configurações. Repetição reinicia o boss sem sair da arena. Trajetórias são previsões aproximadas com o estado atual.

O Laboratório reúne equipamentos e dezessete melhorias com pré-requisitos. O Arquivo reúne registros narrativos, fases, ataques, recordes e nove cores de NEX. Três finais possuem animação, música, legendas e recompensas cosméticas; a escolha do final verdadeiro é salva por campanha.

NEX PRIME requer três núcleos e vinte parries; THE OBSERVER, nove núcleos e trinta Perfect Dodges. TRUE CHAOS exige CHAOS em Mestre ou acima e ambos os guardiões. Mestre e ??? exigem os doze núcleos.

## Preferências

Sete abas: áudio, vídeo, gráficos, jogabilidade, acessibilidade, dispositivos e idioma. Reduza partículas, flashes e tremor, amplie texto, configure HUD ou use assistência. Recordes assistidos são identificados.

Vídeo inclui três modos de janela, quadros, VSync, suavização SSAA e resolução interna do combate. Alterações de modo/dimensões têm reversão temporizada. Tela cheia usa a resolução atual do monitor. A HUD mantém sua resolução ao reduzir o combate para 50%.

Áudio possui volumes separados, graves, limitação de picos e modo suave. Músicas e sons são sintetizados; sons narrativos não são vozes faladas. Conteúdo em Português do Brasil.

## Saves e atualização

Saves: `%APPDATA%\Godot\app_userdata\PROJECT CHAOS\`. A 0.10 lê saves 0.1/0.2/0.3/0.4/0.5/0.6/0.7/0.8/0.9, preenche campos e grava no formato 3, preservando campanhas, moedas, equipamentos e recordes. Estatísticas inexistentes em versões anteriores começam a partir da versão que as introduziu.

`campaigns.json`: três slots. `settings.json`: preferências. `preset_0.json` a `preset_4.json`: desafios; o primeiro também aceita o antigo `preset.json`. Arquivos `.bak` recuperam JSON inválido. Gravação usa arquivo temporário e substituição. Testes e capturas usam pastas isoladas dos saves reais.

## Projeto-fonte

Importe `project.godot` no Godot 4.5.1 e pressione F5. Para exportar, instale templates da mesma versão e escolha Windows Desktop. Crie a pasta irmã `PROJECT_CHAOS_Windows_0.10`, ou escolha outro destino.

```text
godot --path .
godot --headless --path . -- --self-test
godot --headless --path . --export-release "Windows Desktop"
```

`resources/attacks/`: 180 recursos. `resources/combat_balance.tres`: movimento, dash, parry, energia e limites. `scripts/signature_patterns.gd`: sequências próprias dos bosses. `scripts/combat_director.gd`: seleção contextual e revisão de perigos. `scripts/projectile_renderer.gd`: desenho agrupado. `scripts/pattern_engine.gd`: receitas; `boss_library.gd`: fases; `boss_mechanics.gd`: reflexões, reversão e reação. Jogador, combate, interface, renderização, persistência, controles, áudio, tutorial e cinemáticas estão em módulos separados.

Validação da versão: 3.585 verificações de integração, 1.080 execuções de ataques/dificuldades, 90 confrontos assistidos, 50 ondas do Infinito e 249 cenários de esquiva com dano ativo e reprodução exata, além dos onze exercícios e trinta sessões renderizadas. O executável passou pelo combate renderizado, pausa, retorno ao menu e encerramento normal. Os ensaios assistidos não comprovam balanceamento humano. Veja `documentation/VALIDACAO-0.10.md`.

Para repetir testes com saves isolados, use Python 3 e `tools/validate_release.py`. Indique um diretório de saída novo:

```powershell
python tools/validate_release.py --godot "C:/Godot/Godot_v4.5.1-stable_win64_console.exe" --output "C:/ChaosTests/fonte-01" --extended --lifecycle
python tools/validate_release.py --executable "../PROJECT_CHAOS_Windows_0.10/ProjectChaos.exe" --output "C:/ChaosTests/windows-01" --extended --lifecycle
```

O segundo comando também verifica uma sessão gráfica. Logs e saves artificiais permanecem no diretório escolhido. Não execute dois ensaios do projeto-fonte simultaneamente: eles gravam relatórios na documentação. Capturas de revisão: `-- --capture=release`; desempenho com duração fixa: `-- --performance-fixed` ou `-- --performance-fixed --perf-light`; três presets: `-- --performance-test --perf-combat`. Esses modos gráficos precisam de uma tela disponível.

Conceito: documento de Thiago. Implementação, geometria e síntese sonora criadas para este projeto. Godot sob licença MIT: `LICENSE-GODOT.txt` e `THIRD-PARTY-NOTICES.txt`.

Relatórios desta etapa: `documentation/CONTINUACAO-0.10.md`, `ARQUITETURA-0.10.md`, `CONFIGURACAO-DE-ATAQUES.md`, `AUDITORIA-ATAQUES-0.10.md`, `DIFICULDADES-0.10.md` e `BALANCEAMENTO-0.10.md`. Documentos anteriores continuam como histórico.

Novos recordes de Rush separam ordem dos bosses, dificuldades usadas e assistência. No Infinito, a velocidade e a densidade adicionais têm teto, com fases e regras progressivas. As contagens individuais dos bosses começam na 0.6; os dados antigos não são inventados. Consulte `documentation/MATRIZ-REQUISITOS.md` e a especificação original preservada para acompanhar o restante.
