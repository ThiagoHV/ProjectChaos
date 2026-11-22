extends RefCounted
const Data=preload("res://scripts/data.gd")
const Balance=preload("res://resources/combat_balance.tres")
const BENEFITS=["Precisão sem dispersão","Dois caminhos paralelos","Cobertura em leque","Acerto instantâneo","Cobertura ampla de perto","Ataca após refletir nas bordas","Dano alto por impacto","Pressão contínua","Pode atingir mais de uma vez","Protege o entorno antes de seguir a mira","Aceleração progressiva","Três trajetórias após divisão"]
const TRADEOFFS=["Um único caminho de tiro","Intervalo maior que o padrão","Perde eficiência à distância","Exige manter a mira no alvo","Expira após 0,65s","Depende do ângulo das bordas","Disparo lento e cadência baixa","Menor dano por projétil","Velocidade baixa","Liberação atrasada em 0,6s","Começa com velocidade baixa","Divisão exige 0,35s de percurso"]

static func details(index: int) -> String:
	var w=Data.WEAPONS[index]
	var reach="950 px instantâneos" if index==3 else "%.0f px antes de expirar; limitado pela arena" % (w.speed*(0.65 if index==4 else 3))
	if index==9: reach="0,6s em órbita + até 1488 px; limitado pela arena"
	if index==10: reach="400 → 1300 px/s; até 3s, limitado pela arena"
	if index==11: reach="196 px até dividir; filhos por até 3s, limitados pela arena"
	return "Alcance: "+reach+"\nVantagem: "+BENEFITS[index]+"\nLimite: "+TRADEOFFS[index]

static func special_details(index: int,profile: Dictionary) -> String:
	var cost=float(Balance.special_costs[index])*(0.8 if 11 in profile.passives else 1.0)*(0.9 if "energy_cost" in profile.upgrades else 1.0)
	return "Custo atual: %.1f / 100 energia · recarga %.2fs · carga máxima 1s\nReferência sem melhorias: %s" % [cost,Balance.special_recharge,Data.SPECIAL_DESC[index]]

static func draw(n,s: Dictionary) -> void:
	var p: Vector2=s.p
	var direction: Vector2=s.v.normalized()
	var side=direction.orthogonal()
	var c=Data.CYAN
	match int(s.weapon):
		0,7:
			n.draw_line(p-direction*(13 if s.weapon==0 else 22),p,c,3 if s.weapon==0 else 2,true)
		1:
			n.draw_circle(p,s.r,c)
			n.draw_arc(p,s.r+3,0,TAU,12,Color(c,0.5),1,true)
		2,4:
			var r=s.r+2
			n.draw_colored_polygon(PackedVector2Array([p+direction*r,p-direction*r+side*r,p-direction*r-side*r]),c)
		5:
			n.draw_polyline(PackedVector2Array([p+direction*7,p+side*5,p-direction*7,p-side*5,p+direction*7]),c,2,true)
		6,12:
			n.draw_circle(p,s.r,Color(c,0.25))
			n.draw_arc(p,s.r,0,TAU,20,c,2,true)
			n.draw_circle(p,s.r*0.45,Color.WHITE)
		8:
			n.draw_line(p-direction*20,p+direction*8,c,3,true)
			n.draw_line(p-direction*3-side*5,p+direction*6,c,2,true)
			n.draw_line(p-direction*3+side*5,p+direction*6,c,2,true)
		9:
			n.draw_arc(p,7,0,TAU,16,c,2,true)
			n.draw_circle(p,2,Color.WHITE)
		10:
			n.draw_colored_polygon(PackedVector2Array([p+direction*13,p-direction*8+side*4,p-direction*4,p-direction*8-side*4]),c)
		11:
			for i in 3:
				var offset=Vector2.from_angle(s.age*8+i*TAU/3)*5
				n.draw_circle(p+offset,3,c)
