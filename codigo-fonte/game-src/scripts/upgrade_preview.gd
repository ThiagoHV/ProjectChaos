extends RefCounted
const VALUES={
	"attack":["Intervalo entre tiros","100%","90%"],"precision":["Dispersão","100%","85%"],"charge":["Carga máxima do núcleo","100 dano","120 dano"],"energy_cost":["Custo de energia","100%","90%"],"special_damage":["Dano dos especiais","100%","115%"],"combo_power":["Dano em combo 25+","100%","110%"],
	"dash":["Recarga do dash","1,20s","0,95s"],"air":["Aceleração aérea","100%","125%"],"jump":["Pulos por salto","1","2"],"recovery":["Recarga ao pousar","0s","+0,15s"],"dash_length":["Duração do dash","0,16s","0,18s"],"hybrid":["Carga ao transformar","0","+1"],
	"vital":["Vida máxima","base","base +15"],"armor":["Dano / proteção após parry","100% / 0s","90% / 0,20s"],"phase_heal":["Cura por fase","0 HP","5 HP"],"defense_energy":["Energia ao sofrer dano","0","8"],"emergency":["Golpe fatal","derrota","1 HP uma vez"]}

static func describe(key: String,owned: bool=false) -> String:
	var value=VALUES[key]
	return value[0]+": "+value[1]+" → "+value[2]+(" · ATIVA" if owned else "")

static func weapon_compare(current: Dictionary,next: Dictionary) -> String:
	return "Dano/tiro: %.1f → %.1f · Cadência: %.1f → %.1f/s\nProjéteis: %d → %d · Velocidade: %d → %d" % [current.damage,next.damage,1/current.rate,1/next.rate,current.count,next.count,current.speed,next.speed]
