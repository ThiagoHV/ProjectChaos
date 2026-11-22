extends RefCounted
const ReplayInput=preload("res://tests/replay_input.gd")
const Routes=preload("res://scripts/route_forecast.gd")
const Weapons=preload("res://scripts/weapon_presentation.gd")

func run(app,suite,b) -> void:
	print("TEST: revision 0.9")
	app.state.settings=app.State.defaults()
	app.state.settings.assist=false
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	app.state.difficulty=1
	var input=ReplayInput.new()
	input.advance({"jump":true})
	suite.check(input.pressed("jump") and input.down("jump"),"Replay: borda inicial de salto")
	input.advance({"jump":true})
	suite.check(not input.pressed("jump") and input.down("jump"),"Replay: segurar não repete a borda por frame gráfico")
	input.advance({})
	input.advance({"jump":true,"x":1,"y":1})
	suite.check(input.pressed("jump") and is_equal_approx(input.movement().length(),1),"Replay: soltar/reapertar e diagonal normalizada")
	for inverted in [false,true]:
		b.input=ReplayInput.new()
		b.start(2,{"inverted_gravity":inverted})
		b.intro=0
		b.stage="recover"
		b.timer=100
		b.player.p=Vector2(300,514 if inverted else 478)
		b.player.grounded=true
		b.player.v=Vector2.ZERO
		var origin=b.player.p
		var predicted=Routes.path(b,origin,8.0/60)
		for frame in 8:
			b.input.advance({})
			b.step(1.0/60)
		suite.check(absf(b.player.p.x-(300+sin(b.elapsed)*65))<0.01,"Plataforma transporta NEX, gravidade invertida="+str(inverted))
		suite.check(b.player.p.distance_to(predicted[-1])<0.05,"Previsão reproduz transporte real da plataforma")
		b.mechanics.erased[0]=3
		var before=b.player.p
		b.input.advance({})
		b.step(1.0/60)
		suite.check(is_equal_approx(before.x,b.player.p.x) and not b.player.grounded,"Plataforma removida deixa NEX cair, sem teletransporte")
	for weapon in 12:
		suite.check(not Weapons.details(weapon).is_empty() and "Limite:" in Weapons.details(weapon),"Arma tem alcance, vantagem e limitação: "+str(weapon))
	b.input=ReplayInput.new()
	b.start(1,{"lock_phase":true,"hp_scale":10})
	b.intro=0
	b.stage="attack"
	b.current_attack=app.Library.for_phase(1,1)[0]
	app.state.profile().weapon=3
	b.player.fire(b)
	suite.check(b.player.beam_length==950,"Laser principal desenha o mesmo alcance usado na colisão")
	app.state.profile().special=5
	b.player.special(b)
	suite.check(b.player.beam_length==1200,"Raio Absoluto desenha alcance próprio")
	app.state.profile().passives=[11]
	app.state.profile().upgrades=["energy_cost"]
	suite.check("28.8" in Weapons.special_details(0,app.state.profile()),"Arsenal mostra custo acumulado das melhorias")
	b.player.rupture=100
	b.input.advance({"rupture":true})
	b.player.update(1.0/60,b)
	suite.check(b.stage=="recover" and b.stats.interruptions==1 and b.player.rupture==0,"Ruptura interrompe emissão permitida e consome barra uma vez")
	suite.check(b.player.rupture_fx>0 and b.enemy_time==1,"Ruptura tem expansão visual sem alterar relógio dos inimigos")
	for boss in [11,12]:
		b.start(boss,{"phase":5 if boss==11 else 6,"lock_phase":true})
		b.intro=0
		b.stage="attack"
		b.current_attack=app.Library.for_phase(boss,b.phase).filter(func(a): return a.display_name in ["THE IMPOSSIBLE","TRUE IMPOSSIBLE"])[0]
		b.interrupt_by_rupture()
		suite.check(b.stage=="attack","Ruptura preserva coreografia final de "+str(boss))
	b.transition=1
	b.stage="transition"
	b.interrupt_by_rupture()
	suite.check(b.stage=="transition","Ruptura não rompe transição")
	b.input=app.input
	var rules=preload("res://scripts/run_rules.gd")
	var maximum=100.0
	for i in 100: maximum=rules.infinite_reward(100,maximum,maximum,1,1).max_hp
	suite.check(maximum==160,"Infinito limita crescimento de vida após cem melhorias")
	var reward=rules.infinite_reward(100,160,80,1,1)
	suite.check(reward.extra_dash and reward.max_hp==160 and reward.hp==90,"Estrutura no teto concede dash temporário e recuperação limitada")
	reward=rules.infinite_reward(1,1,1,1,5)
	suite.check(reward.max_hp==1 and reward.hp==1 and reward.extra_dash,"Escolha de Infinito preserva 1 HP em ???")
	var renderer=preload("res://scripts/render.gd").new()
	for scale in [0.85,1.0,1.2]:
		var size=roundi(13*scale)
		var value=renderer.fitted("TEMPESTADE DE FRAGMENTOS · RUPTURA [Controle com nome muito longo]",size,160)
		suite.check(renderer.font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=160,"HUD mantém texto no limite com escala "+str(scale))
	app.input.setup()
	app.input.bind("pause",{"type":"key","code":KEY_P})
	b.pad_active=false
	suite.check("P" in renderer.hint(b,"pause") and "Start" not in renderer.hint(b,"pause"),"HUD usa remapeamento desktop ativo")
	b.pad_active=true
	suite.check("P"!=renderer.hint(b,"pause") and renderer.hint(b,"pause")==app.input.label("pause","pad"),"HUD troca dicas ao controle ativo")
	b.pad_active=false
	app.input.setup()
	# The batched fast path must match shared motion, including delayed shots.
	for kind in ["circle","triangle","square"]:
		for delay in [0.0,0.2,1.0]:
			b.start(1,{"training":true})
			b.player.p=Vector2(100,600)
			var shot=b.add_bullet(Vector2(1000,250),Vector2(-31,17),kind)
			shot.delay=delay
			var expected=shot.duplicate(true)
			for frame in 30:
				preload("res://scripts/projectile_motion.gd").advance(expected,1.0/60,b,[])
				b.update_projectiles(1.0/60)
			suite.check(shot.p.is_equal_approx(expected.p) and is_equal_approx(shot.age,expected.age) and is_equal_approx(shot.life,expected.life),"Lote de movimento preserva aviso, posição e duração: "+kind+" / "+str(delay))
	app.state.settings=app.State.defaults()
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.profile().passives=[8]
	b.start(1,{"training":false})
	b.player.healed=11.5
	b.player.hp=b.player.max_hp-10
	b.player.regen_timer=10
	b.input=ReplayInput.new()
	b.player.update(1.0/60,b)
	suite.check(b.player.healed==12 and is_equal_approx(b.player.hp,b.player.max_hp-9.5),"Cura passiva respeita teto exato mesmo após dano fracionário")
	b.input=app.input
	app.state.slots=[app.State.fresh(),{},{}]
