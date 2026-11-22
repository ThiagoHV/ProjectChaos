extends RefCounted
## Balanceamento e conteúdo desta edição. Os ataques são famílias reutilizáveis.
const CYAN = Color("52ede0")
const PINK = Color("f06aa0")
const GOLD = Color("f4ca66")
const PURPLE = Color("a86cea")
const INK = Color("10182c")
const DIFFICULTIES = [
	{"name":"Casual", "hp":150, "boss":0.7, "speed":0.8, "density":0.75},
	{"name":"Normal", "hp":100, "boss":1.0, "speed":1.0, "density":1.0},
	{"name":"Difícil", "hp":80, "boss":1.3, "speed":1.15, "density":1.2},
	{"name":"Insano", "hp":55, "boss":1.6, "speed":1.3, "density":1.4},
	{"name":"Mestre", "hp":35, "boss":2.0, "speed":1.45, "density":1.6},
	{"name":"???", "hp":1, "boss":2.5, "speed":1.6, "density":1.8}
]
const BOSSES = [
	{"name":"AXIOM", "title":"O TRIÂNGULO PRIMORDIAL", "element":"Forma", "color":"5a9ee8", "sides":3, "hp":900, "mode":0, "attacks":["fan","wave","beam","rain"], "quote":"Toda forma começa com uma regra."},
	{"name":"ORBIT", "title":"O GUARDIÃO CIRCULAR", "element":"Movimento", "color":"52ede0", "sides":40, "hp":1150, "mode":1, "attacks":["ring","spiral","orbit","seek"], "quote":"Nada permanece imóvel. Nem você."},
	{"name":"SHIFT", "title":"O CUBO INSTÁVEL", "element":"Espaço", "color":"b184fa", "sides":4, "hp":1200, "mode":0, "attacks":["rain","slam","wall","cross"], "quote":"O chão é apenas uma hipótese."},
	{"name":"PRISM", "title":"O FRAGMENTADOR", "element":"Luz", "color":"ed9cfa", "sides":4, "hp":1350, "mode":1, "attacks":["reflect","beam","bounce","cross"], "quote":"Toda luz revela outra direção."},
	{"name":"TEMPO", "title":"O RELÓGIO VIVO", "element":"Tempo", "color":"f4ca66", "sides":12, "hp":1500, "mode":1, "attacks":["clock","frozen","pendulum","spiral"], "quote":"Você não pode parar o próximo segundo."},
	{"name":"VECTOR", "title":"O MANIPULADOR", "element":"Direção", "color":"f47c78", "sides":3, "hp":1550, "mode":0, "attacks":["force","fan","rain","wall"], "quote":"Até a resistência tem uma direção."},
	{"name":"GLITCH", "title":"O ERRO VIVO", "element":"Informação", "color":"93f494", "sides":5, "hp":1650, "mode":1, "attacks":["clone","zigzag","rain","beam"], "quote":"ERRO: a consciência não deveria existir."},
	{"name":"FRACTAL", "title":"O INFINITO", "element":"Repetição", "color":"6ad5f0", "sides":6, "hp":1800, "mode":1, "attacks":["split","ring","spiral","cross"], "quote":"O todo se repete em cada fragmento."},
	{"name":"NULL", "title":"O DEVORADOR", "element":"Existência", "color":"d9e3f7", "sides":40, "hp":1850, "mode":0, "attacks":["void","shrink","ring","beam"], "quote":"O vazio também ocupa espaço."},
	{"name":"ECLIPSE", "title":"O DUAL", "element":"Dualidade", "color":"f4ca66", "sides":40, "hp":2000, "mode":1, "attacks":["dual","beam","orbit","ring"], "quote":"Luz e sombra compartilham o mesmo núcleo."},
	{"name":"ENTROPY", "title":"O DESTRUIDOR", "element":"Entropia", "color":"f79966", "sides":7, "hp":2200, "mode":0, "attacks":["split","rain","wave","spiral"], "quote":"Toda ordem tem um último instante."},
	{"name":"CHAOS", "title":"O ARQUITETO ABSOLUTO", "element":"Criação", "color":"cc5af2", "sides":8, "hp":3000, "mode":0, "attacks":["fan","spiral","reflect","split","dual","void"], "quote":"Eu quebrei as regras. Você pode reescrevê-las."},
	{"name":"TRUE CHAOS", "title":"A ORDEM ALÉM DO CAOS", "element":"Verdade", "color":"f0a5ff", "sides":10, "hp":3600, "mode":0, "attacks":["split","spiral","reflect"], "quote":"A criação nunca teve uma última forma."},
	{"name":"NEX PRIME", "title":"O REFLEXO SUPERIOR", "element":"Consciência", "color":"e3e9ff", "sides":4, "hp":1900, "mode":1, "attacks":["fan","beam","slam"], "quote":"Eu sou a escolha que você ainda não fez."},
	{"name":"THE OBSERVER", "title":"A MEMÓRIA DO MOVIMENTO", "element":"Observação", "color":"f4ca66", "sides":6, "hp":2100, "mode":1, "attacks":["seek","beam","void"], "quote":"Eu conheço o caminho que você deixou para trás."}
]
const CHAPTERS = ["I  /  A FUNDAÇÃO", "II  /  A DISTORÇÃO", "III  /  A CORRUPÇÃO", "IV  /  O COLAPSO"]
const WEAPONS = [
	{"name":"Disparo Padrão", "desc":"5 de dano • 5 tiros/s • preciso", "cost":0, "rate":0.2, "damage":5.0, "speed":850.0, "count":1, "spread":0.0},
	{"name":"Duplo Núcleo", "desc":"Dois tiros paralelos • cadência menor", "cost":120, "rate":0.28, "damage":4.5, "speed":820.0, "count":2, "spread":0.02},
	{"name":"Rajada Tripla", "desc":"Leque de 3 • forte de perto", "cost":160, "rate":0.38, "damage":5.0, "speed":760.0, "count":3, "spread":0.16},
	{"name":"Laser Concentrado", "desc":"Feixe contínuo • precisão elevada", "cost":240, "rate":0.08, "damage":2.2, "speed":1500.0, "count":1, "spread":0.0},
	{"name":"Fragmentador", "desc":"Leque de 5 • alcance curto", "cost":180, "rate":0.55, "damage":5.0, "speed":650.0, "count":5, "spread":0.13},
	{"name":"Ricochete", "desc":"Rebate nas bordas até duas vezes", "cost":220, "rate":0.25, "damage":6.0, "speed":720.0, "count":1, "spread":0.0},
	{"name":"Pulso Pesado", "desc":"28 de dano • lento e volumoso", "cost":260, "rate":0.95, "damage":28.0, "speed":470.0, "count":1, "spread":0.0},
	{"name":"Rajada Rápida", "desc":"12 tiros/s • dispersão alternada", "cost":280, "rate":0.08, "damage":2.0, "speed":900.0, "count":1, "spread":0.0},
	{"name":"Perfurante", "desc":"Atravessa e atinge novamente após 0,15s", "cost":300, "rate":0.5, "damage":10.0, "speed":380.0, "count":1, "spread":0.0},
	{"name":"Orbital", "desc":"Orbita NEX por 0,6s e segue a mira", "cost":320, "rate":0.3, "damage":9.0, "speed":620.0, "count":1, "spread":0.0},
	{"name":"Lança Prisma", "desc":"Projétil acelera de 400 a 1300", "cost":340, "rate":0.45, "damage":15.0, "speed":400.0, "count":1, "spread":0.0},
	{"name":"Núcleo Instável", "desc":"Divide em três após 0,35s", "cost":380, "rate":0.65, "damage":8.0, "speed":560.0, "count":1, "spread":0.0}
]
const SPECIALS = ["Núcleo Explosivo", "Pulso Temporal", "Escudo de Emergência", "Nova Radial", "Impulso Prismático", "Raio Absoluto", "Campo Magnético", "Tempestade de Fragmentos"]
const SPECIAL_DESC = ["40 energia • disparo carregável de 65–100", "45 energia • campo de 230px a 30% por 3s", "50 energia • invulnerável por 1,6s", "50 energia • 16 disparos radiais", "35 energia • avanço que atinge em linha", "70 energia • feixe de 90 de dano", "45 energia • repele projéteis por 3s", "60 energia • leque de 15 fragmentos"]
const SPECIAL_REQUIREMENTS = [0,5,0,10,6,12,7,8]
const WEAPON_CORE = {1:6,3:3,4:0}
const CORE_REWARDS = ["Fragmentador básico","Melhoria de dash","Treinamento híbrido","Laser Concentrado","Pulso Temporal","Impulso Prismático","Projétil Duplicador · Duplo Núcleo","Fragmentação Avançada · Fragmentação Extra","Escudo Prismático","Nova Radial","Confronto final","Final normal"]
const PASSIVES = ["Núcleo de Resistência", "Núcleo de Mobilidade", "Sobrecarga", "Reflexo Aprimorado", "Dash Fantasma", "Escudo Prismático", "Núcleo de Energia", "Precisão Absoluta", "Recuperação Lenta", "Pulso de Impacto", "Fragmentação Extra", "Economia de Energia", "Proteção Temporal", "Amplificador de Ruptura", "Condutor Prismático", "Sincronia Perfeita"]
const PASSIVE_DESC = ["+20 HP", "+12% velocidade", "+15% dano; -10 HP", "Parry: 0,22s", "Dash: proteção por 0,16s", "Absorve 1 impacto por batalha", "+2 energia por segundo", "Dispersão -40%", "Cura 2 HP/10s, máximo 12", "Ao sofrer dano: 2 tiros de impacto", "Fragmentador: 2 tiros extras", "Especiais custam 20% menos", "Dano recebido desacelera tiros 1s", "Ruptura: +50% dano", "Parry: +8 energia", "Perfect: +4 Ruptura"]
const PASSIVE_REQUIREMENTS = [0,0,0,0,2,9,2,1,4,4,8,5,6,7,8,9]
const UPGRADES = [
	["attack","ATAQUE · Cadência +11%",150,""], ["precision","ATAQUE · Dispersão -15%",140,"attack"], ["charge","ATAQUE · Carga especial +20 dano",180,"attack"], ["energy_cost","ATAQUE · Custo especial -10%",220,"charge"], ["special_damage","ATAQUE · Especial +15% dano",250,"charge"], ["combo_power","ATAQUE · +10% dano em combo 25",300,"precision"],
	["dash","MOBILIDADE · Recarga 0,95s",160,""], ["air","MOBILIDADE · Aceleração aérea +25%",150,"dash"], ["jump","MOBILIDADE · Pulo duplo",200,"dash"], ["recovery","MOBILIDADE · Pousar recupera 0,15s de dash",220,"air"], ["dash_length","MOBILIDADE · Dash +0,02s",260,"jump"], ["hybrid","MOBILIDADE · Transição repõe 1 dash",280,"dash_length"],
	["vital","SOBREVIVÊNCIA · +15 HP",180,""], ["armor","SOBREVIVÊNCIA · Escudo reativo + resistência",190,"vital"], ["phase_heal","SOBREVIVÊNCIA · Cura 5 HP por fase",230,"vital"], ["defense_energy","SOBREVIVÊNCIA · Dano recebido dá 8 energia",220,"armor"], ["emergency","SOBREVIVÊNCIA · Sobrevive a 1 golpe fatal",350,"phase_heal"]
]
const ATTACK_NAMES = {"fan":"LEQUE GEOMÉTRICO", "wave":"ONDA DE SOLO · SALTE", "beam":"MIRA REGISTRADA · DESVIE", "rain":"CHUVA · BUSQUE A ABERTURA", "ring":"ANEL EM EXPANSÃO", "spiral":"ESPIRAL DUPLA", "orbit":"SATÉLITES ORBITAIS", "seek":"PERSEGUIÇÃO LIMITADA", "slam":"IMPACTO · SAIA DA MARCA", "wall":"PAREDE COM PASSAGEM", "cross":"FOGO CRUZADO", "reflect":"REFLEXÃO PRISMÁTICA", "bounce":"RICOCHETE", "clock":"DOZE SEGUNDOS", "frozen":"SUSPENSÃO TEMPORAL", "pendulum":"PÊNDULO", "force":"CAMPO VETORIAL →", "clone":"PROJEÇÕES", "zigzag":"ERRO DE DIREÇÃO", "split":"DIVISÃO FRACTAL", "void":"EXPANSÃO DO VAZIO", "shrink":"COMPRESSÃO DA ARENA", "dual":"DOIS NÚCLEOS"}

const PHASE_NAMES = [["PRIMEIRO PRINCÍPIO", "DIVISÃO", "FORMA PERFEITA"], ["ROTAÇÃO", "GRAVITAÇÃO", "ÓRBITA IMPOSSÍVEL"], ["ESTABILIDADE", "INVERSÃO", "INSTABILIDADE"], ["REFLEXÃO", "REFRAÇÃO", "ESPECTRO ABSOLUTO"], ["SEGUNDOS", "PARADOXO", "ÚLTIMO SEGUNDO"], ["IMPULSO", "INVERSÃO", "VETORES ABSOLUTOS"], ["ERRO", "DUPLICAÇÃO", "FALHA CRÍTICA"], ["PADRÕES", "MULTIPLICAÇÃO", "INFINITO"], ["AUSÊNCIA", "CONSUMO", "O VAZIO"], ["LUZ", "SOMBRA", "FUSÃO"], ["DESORDEM", "DECOMPOSIÇÃO", "CAOS CONTROLADO"], ["CRIAÇÃO", "EXPANSÃO", "DISTORÇÃO", "COLAPSO", "RUPTURA FINAL"], ["PERFECT FRACTURE", "ABSOLUTE ORDER", "SINGULARITY ZERO", "CHAOTIC REBIRTH", "REALITY OVERRIDE", "TRUE IMPOSSIBLE"], ["REFLEXO", "CONTRA-ATAQUE", "ASCENSÃO"], ["REGISTRO", "PREVISÃO", "ANÁLISE FINAL"]]
