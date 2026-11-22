extends RefCounted
const TITLES=["MOVIMENTO","PULO","DASH","MIRA","ATAQUE","DESVIO","PARRY","PERFECT DODGE","RUPTURA","ARENA LIVRE","TRANSFORMAÇÃO"]
const HELP=["Mova NEX para a marca à direita.","Pule até a marca acima de NEX.","Use dash para atravessar a marca.","Mire no alvo geométrico à direita.","Acerte o alvo com seu ataque principal.","Saia da trajetória do projétil sem usar parry.","Rebata o projétil com + quando ele se aproximar.","Use dash quando o projétil passar rente a NEX.","Sua barra está cheia. Ative a Ruptura.","Movimente-se para cima até alcançar a marca.","Observe a transformação e alcance a marca."]
var step=0
var age=0.0
var elapsed=0.0
var baseline={}
var marker=Vector2.ZERO
var announced=false
var done=false

func controls_hint(b) -> String:
	var pad=b.pad_active or b.input.profile_mode(b.state.settings)==3
	var device="pad" if pad else "desktop"
	if step==3:
		if b.state.settings.assist: return "MIRA ASSISTIDA ATIVA · Ajuste em Configurações para praticar a mira manual."
		if pad: return "MIRAR · Use o analógico de mira configurado."
		if b.input.profile_mode(b.state.settings)!=1: return "MIRAR · Mova o mouse até o alvo."
		return "MIRAR · "+b.input.label("aim_up",device)+" / "+b.input.label("aim_left",device)+" / "+b.input.label("aim_down",device)+" / "+b.input.label("aim_right",device)
	var actions=["right","jump","dash","","fire","jump","parry","dash","rupture","up","up"][step]
	if pad and step in [0,9,10]: return "MOVER · Use o analógico de movimento configurado."
	var result="COMANDO · "+b.input.label(actions,device)
	if step in [2,7]: result+=" · Direcione o movimento antes de usar dash."
	return result

func setup(b,exercise: int=0) -> void:
	step=clampi(exercise,0,10)
	done=false
	enter(b)

func enter(b) -> void:
	age=0
	announced=false
	b.clear_bullets()
	b.shots.clear()
	b.hazards.clear()
	b.world_events.clear()
	b.hitstop=0
	b.player.p=Vector2(350,607)
	b.player.v=Vector2.ZERO
	b.player.invulnerable=0
	b.player.dash_time=0
	b.player.dash_reload=0
	b.player.parry_time=0
	b.player.parry_reload=0
	b.player.fire_reload=0
	b.player.special_reload=0
	b.player.jump_buffer=0
	b.player.coyote=0
	b.player.jumps=0
	b.player.grounded=true
	b.player.charge=0
	b.player.charge_active=false
	b.player.beam_time=0
	b.player.fire_toggled=false
	b.player.trail.clear()
	if step==3: b.player.aim=Vector2.LEFT
	b.player.charges=b.player.max_charges
	b.player.rupture=100 if step==8 else 0
	b.mode=1 if step==9 else 0
	b.gravity=1
	b.stage="tutorial"
	b.boss_pos=Vector2(940,440)
	marker=Vector2(620,607)
	if step==1: marker=Vector2(350,490)
	if step==3 or step==4: marker=b.boss_pos
	if step==9: marker=Vector2(350,340)
	if step==10: marker=Vector2(640,340)
	baseline=b.stats.duplicate(true)
	b.update_platforms()

func update(dt: float,b) -> void:
	if done: return
	age+=dt
	elapsed+=dt
	b.stage="tutorial"
	b.attack_label="EXERCÍCIO %02d / 11 · %s" % [step+1,TITLES[step]]
	if step in [5,6,7] and age>1.5 and b.bullets.is_empty():
		b.add_bullet(Vector2(b.player.p.x+230,b.player.p.y),Vector2.LEFT*155,"circle",step==6)
		age=0
	if step==10 and not announced:
		b.queue_world("mode",Vector2(1,0),1.5)
		announced=true
	var success=false
	match step:
		0,1,9: success=b.player.p.distance_to(marker)<45
		2: success=b.stats.dashes>baseline.dashes and b.player.p.x>500
		3: success=b.player.aim.dot((marker-b.player.p).normalized())>0.99 and age>0.8
		4: success=b.stats.hits>baseline.hits
		5: success=b.stats.get("avoided",0)>baseline.get("avoided",0)
		6: success=b.stats.parries>baseline.parries
		7: success=b.stats.dodges>baseline.dodges
		8: success=b.stats.ruptures>baseline.ruptures
		10: success=b.mode==1 and b.player.p.distance_to(marker)<45
	if success:
		b.audio.cue("parry")
		step+=1
		if step>10:
			done=true
			b.finish(true)
		else: enter(b)
