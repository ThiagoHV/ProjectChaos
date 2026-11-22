# Estado da entrega — candidata 0.10

05/11/2026 · Windows x86-64 · Godot 4.5.1. Versões anteriores preservadas.

## Implementação desta revisão

Avisos de ameaça corrigidos para câmera/zoom e agrupados no desenho. Tutorial com comandos ativos/remapeados, limpeza entre exercícios e execução completa por entradas. Cache limitado de texto, ajuste correto de reticências, geometria reutilizada e preparação de projéteis otimizada. Permanecem os quinze bosses, 180 ataques, quatro capítulos, seis dificuldades, equipamentos, três finais e modos existentes.

## Evidência

3.585 verificações no fonte limpo e no EXE; 1.080 execuções de ataques; 90 confrontos assistidos; cinquenta ondas; 249 cenários de esquiva; onze exercícios reproduzidos; trinta sessões renderizadas com pausa, troca gráfica e retorno ao menu. Memória do processo Windows amostrada. Pacotes conferidos por CRC e SHA256.

## Pendências

Há uma falha intermitente ao fechar o jogo: o Windows registrou acesso inválido no módulo gráfico Intel `igxelpicd64.dll`. As repetições posteriores fecharam normalmente, mas a causa e a correção continuam abertas; consulte `native-shutdown-0.10.json`. A entrega é candidata, não uma versão final sem falhas conhecidas.

O pacote inclui **Iniciar modo alternativo.cmd**, que usa o mesmo jogo por ANGLE/Direct3D 11. Essa alternativa passou por combate, três presets, três encerramentos e mais trinta ciclos renderizados nesta máquina. Consulte `angle-validation-0.10.json`; o problema original não é considerado resolvido.

O custo de desenho caiu nas duas comparações alternadas com a 0.9, mas a constância de 60 FPS ainda não foi certificada. Campanha/avaliação humana, escuta prolongada, controles físicos, outras GPUs/monitores, falhas físicas de disco e sessões maiores continuam pendentes. Não há certificação integral do mega prompt nem percentual arbitrário de conclusão.

Detalhes em `documentation/VALIDACAO-0.10.md`, `CONTINUACAO-0.10.md`, `FECHAMENTO-DO-PROMPT-0.10.md` e `requirements-matrix.json`, que preserva as 81 seções originais.
