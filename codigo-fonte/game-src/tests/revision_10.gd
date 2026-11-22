extends RefCounted
const Indicators=preload("res://scripts/threat_indicators.gd")
const Render=preload("res://scripts/render.gd")

func run(app,suite,b) -> void:
	print("TEST: revision 0.10")
	app.state.settings=app.State.defaults()
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	b.start(0,{"training":true})
	b.player.p=Vector2(640,380)
	var shot=b.add_bullet(Vector2(80,380),Vector2.RIGHT*100)
	b.view_zoom=1.1
	suite.check(Indicators.needs_warning(shot,b),"Zoom: projétil dentro da arena mas fora da imagem gera aviso")
	b.view_zoom=0.94
	shot.p=Vector2(40,380)
	suite.check(not Indicators.needs_warning(shot,b),"Zoom aberto: projétil já visível não gera falso aviso")
	b.camera_offset=Vector2(-80,0)
	suite.check(Indicators.needs_warning(shot,b),"Aviso acompanha deslocamento de câmera")
	shot.v=Vector2.LEFT*100
	suite.check(not Indicators.needs_warning(shot,b),"Projétil que se afasta não gera aviso de aproximação")
	b.clear_bullets()
	b.view_zoom=1.1
	b.camera_offset=Vector2.ZERO
	for i in 1400: b.add_bullet(Vector2(70,160+i%440),Vector2.RIGHT*100)
	var original=b.bullets.duplicate(true)
	var indicators=Indicators.new()
	suite.check(indicators.prepare(b)==1400,"Todos os 1400 avisos cabem no lote, sem ocultar ameaças")
	for i in [0,699,1399]:
		var edge=Vector2(indicators.buffer[i*8+3],indicators.buffer[i*8+7])
		suite.check(edge.x>=72 and edge.x<=1208 and edge.y>=152 and edge.y<=608,"Aviso permanece na região legível da HUD")
	suite.check(original==b.bullets,"Preparação dos avisos não modifica projéteis")
	b.clear_bullets()
	suite.check(indicators.prepare(b)==0,"Limpar combate remove todos os avisos")
	var render=Render.new()
	for size in [10,13,20]:
		for width in [0.0,5.0,80.0,400.0]:
			var value=render.fitted("TRANSFORMAÇÃO · Projétil Duplicador · Teclado",size,width)
			suite.check(render.font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=width,"Texto cabe mesmo em espaços menores que uma reticência")
			suite.check(render.fitted("TRANSFORMAÇÃO · Projétil Duplicador · Teclado",size,width)==value,"Cache reproduz texto medido")
	for i in 1000: render.fitted("Recarga "+str(i),12,100)
	suite.check(render.fitted_cache.size()<=256,"Textos dinâmicos não fazem cache crescer indefinidamente")
	b.start(0,{"training":true,"tutorial":2})
	b.player.dash_time=0.1
	b.player.parry_time=0.1
	b.player.jump_buffer=0.12
	b.add_shot(b.player.p,Vector2.RIGHT*100,10,3,0)
	b.tutorial.step=3
	b.tutorial.enter(b)
	suite.check(b.player.dash_time==0 and b.player.parry_time==0 and b.player.jump_buffer==0 and b.shots.is_empty(),"Exercício novo não herda ações nem tiros anteriores")
	suite.check(b.player.aim==Vector2.LEFT,"Exercício de mira exige orientar NEX para o alvo")
	b.input=app.input
	app.input.setup()
	app.input.bind("parry",{"type":"key","code":KEY_P})
	b.tutorial.step=6
	suite.check("P" in b.tutorial.controls_hint(b),"Tutorial mostra o parry remapeado")
	app.state.settings.input_preset=1
	app.input.bind("aim_up",{"type":"key","code":KEY_I})
	b.tutorial.step=3
	suite.check("I" in b.tutorial.controls_hint(b),"Tutorial mostra teclas de mira remapeadas")
	app.input.setup()
	app.state.settings=app.State.defaults()
