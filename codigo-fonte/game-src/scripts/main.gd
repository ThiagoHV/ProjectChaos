extends Node2D
const Data = preload("res://scripts/data.gd")
const State = preload("res://scripts/state.gd")
const Controls = preload("res://scripts/controls.gd")
const Audio = preload("res://scripts/audio.gd")
const Battle = preload("res://scripts/battle.gd")
const UI = preload("res://scripts/ui.gd")
const Library=preload("res://scripts/boss_library.gd")
const Progression=preload("res://scripts/progression.gd")
var state = State.new()
var input = Controls.new()
var audio = Audio.new()
var ui = UI.new()
var renderer = preload("res://scripts/render.gd").new()
var layer: CanvasLayer
var host: Control
var battle
var time = 0.0
var screen = "splash"
var mode = "campaign"
var wave = 1
var run_assisted=false
var run_difficulties: Array=[]
var rush_index = 0
var rush_total_time = 0.0
var back: Callable
var settings_before: Dictionary = {}
var video_countdown = 0.0
var video_previous: Dictionary = {}
var video_dialog: ConfirmationDialog
var binding_action = ""
var binding_secondary = false
var bind_label: Label
var result_won = false
var result_details: Dictionary={}
var last_options: Dictionary = {}
var custom_boss = 0
var custom_phase = 1
var custom_speed = 1.0
var custom_hp = 100
var custom_scale = 1.0
var custom_pattern = ""
var capture_mode = ""
var capture_done = false
var test_mode = false
var test_suite
var rush_order: Array=[]
var rush_completed=0
var rush_results: Dictionary={}
var custom_invulnerable=false
var training_invulnerable=true
var custom_trajectories=false
var ending_kind="normal"
var extension=preload("res://scripts/expansion_ui.gd").new()
var custom_extra=preload("res://scripts/challenge.gd").defaults()
var preset_slot=0
var settings_menu=preload("res://scripts/settings_menu.gd").new()
var world_container: SubViewportContainer
var world_view: SubViewport
var hud
var cinematic
var autosave_timer=0.0
var save_indicator: Label
var device_notice=""
var device_notice_until=0

func _ready() -> void:
	get_tree().auto_accept_quit=false
	extension.app=self
	settings_menu.app=self
	test_mode = "--soak-test" in OS.get_cmdline_user_args() or "--catalog-test" in OS.get_cmdline_user_args() or "--closure-test" in OS.get_cmdline_user_args() or "--completion-test" in OS.get_cmdline_user_args() or "--fairness-test" in OS.get_cmdline_user_args() or "--self-test" in OS.get_cmdline_user_args() or "--balance-test" in OS.get_cmdline_user_args() or "--performance-test" in OS.get_cmdline_user_args()
	test_mode=test_mode or "--smoke-test" in OS.get_cmdline_user_args() or "--evasion-test" in OS.get_cmdline_user_args() or "--evasion-replay" in OS.get_cmdline_user_args()
	test_mode=test_mode or "--performance-fixed" in OS.get_cmdline_user_args()
	test_mode=test_mode or "--combination-replay" in OS.get_cmdline_user_args()
	test_mode=test_mode or "--tutorial-replay" in OS.get_cmdline_user_args()
	test_mode=test_mode or "--lifecycle-test" in OS.get_cmdline_user_args()
	if test_mode:
		state.root_path = "user://tests/"
		DirAccess.make_dir_recursive_absolute(state.root_path)
	state.load_all()
	input.setup(state.settings.bindings)
	state.apply_video()
	audio.state = state
	add_child(audio)
	layer = CanvasLayer.new()
	add_child(layer)
	host = Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.theme = ui.theme()
	layer.add_child(host)
	ui.host = host
	ui.audio = audio
	save_indicator=Label.new()
	save_indicator.position=Vector2(940,688)
	save_indicator.size=Vector2(280,24)
	save_indicator.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	save_indicator.add_theme_font_size_override("font_size",12)
	save_indicator.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(save_indicator)
	Input.joy_connection_changed.connect(joy_connection)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="): capture_mode = arg.trim_prefix("--capture=")
	if "--lifecycle-test" in OS.get_cmdline_user_args():
		test_suite=preload("res://tests/lifecycle_10.gd").new()
		test_suite.run.call_deferred(self)
	elif "--tutorial-replay" in OS.get_cmdline_user_args():
		test_suite=preload("res://tests/tutorial_replay.gd").new()
		test_suite.run.call_deferred(self)
	elif "--combination-replay" in OS.get_cmdline_user_args():
		test_suite=preload("res://tests/combination_replay.gd").new()
		test_suite.run.call_deferred(self)
	elif "--performance-fixed" in OS.get_cmdline_user_args():
		test_suite=preload("res://tests/performance_fixed.gd").new()
		test_suite.run.call_deferred(self)
	elif "--evasion-replay" in OS.get_cmdline_user_args():
		test_suite=preload("res://tests/evasion_replay.gd").new()
		test_suite.run.call_deferred(self)
	elif "--evasion-test" in OS.get_cmdline_user_args():
		test_suite=preload("res://tests/evasion_08.gd").new()
		test_suite.run.call_deferred(self)
	elif "--smoke-test" in OS.get_cmdline_user_args():
		test_suite=preload("res://tests/smoke_07.gd").new()
		test_suite.run.call_deferred(self)
	elif "--soak-test" in OS.get_cmdline_user_args():
		test_suite=preload("res://tests/endurance_07.gd").new()
		test_suite.run.call_deferred(self)
	elif "--catalog-test" in OS.get_cmdline_user_args():
		test_suite=preload("res://tests/catalog_07.gd").new()
		test_suite.run.call_deferred(self)
	elif "--closure-test" in OS.get_cmdline_user_args():
		test_suite=preload("res://tests/closure_runner.gd").new()
		test_suite.run.call_deferred(self)
	elif "--completion-test" in OS.get_cmdline_user_args():
		test_suite=preload("res://tests/completion_runner.gd").new()
		test_suite.run.call_deferred(self)
	elif "--fairness-test" in OS.get_cmdline_user_args():
		test_suite=preload("res://tests/fairness_runner.gd").new()
		test_suite.run.call_deferred(self)
	elif "--performance-test" in OS.get_cmdline_user_args():
		test_suite=preload("res://tests/performance.gd").new()
		test_suite.run.call_deferred(self)
	elif "--balance-test" in OS.get_cmdline_user_args():
		test_suite=preload("res://tests/balance_matrix.gd").new()
		test_suite.run.call_deferred(self)
	elif test_mode:
		test_suite=preload("res://tests/suite.gd").new()
		test_suite.run.call_deferred(self)
	else:
		show_splash()
		if capture_mode == "menu": show_main()
		elif capture_mode == "battle":
			mode = "training"
			begin(1,{"training":true,"phase":2,"pattern":"b01_a05"})
			battle.intro = 0
			battle.stage = "recover"
			state.settings.assist = true
		elif capture_mode == "all":
			capture_done=true
			capture_all.call_deferred()
		elif capture_mode=="features":
			capture_done=true
			capture_features.call_deferred()
		elif capture_mode=="completion":
			capture_done=true
			capture_completion.call_deferred()
		elif capture_mode=="revision10":
			capture_done=true
			capture_revision10.call_deferred()
		elif capture_mode=="release":
			capture_done=true
			capture_release.call_deferred()
		elif capture_mode=="bosses":
			capture_done=true
			capture_bosses.call_deferred()

func _draw() -> void:
	if screen=="splash": renderer.opening(self,time); return
	if battle == null or not is_instance_valid(battle): renderer.backdrop(self,time,screen in ["main","splash","play","ending"])

func _process(dt: float) -> void:
	time += dt
	if is_instance_valid(save_indicator):
		save_indicator.position.y=620 if screen in ["ending","chapter"] else 688
		save_indicator.text="PROGRESSO SALVO" if Time.get_ticks_msec()-state.last_saved_msec<1800 else ""
		if Time.get_ticks_msec()<device_notice_until: save_indicator.text=device_notice
		if not state.save_error.is_empty(): save_indicator.text="FALHA AO SALVAR"
		save_indicator.add_theme_color_override("font_color",Data.CYAN if state.save_error.is_empty() else Data.PINK)
	ui.update(dt)
	ui.navigation_update(dt,screen!="battle" and binding_action.is_empty())
	if not test_mode and capture_mode.is_empty() and not state.slots[state.active_slot].is_empty():
		state.profile().session_time+=dt
		autosave_timer+=dt
		if autosave_timer>=60:
			autosave_timer=0
			state.save_campaign()
	queue_redraw()
	if screen == "splash" and time>3.4: show_main()
	if video_countdown>0:
		video_countdown -= dt
		video_dialog.dialog_text = "Manter este modo de tela?\nReversão automática em %d segundos." % ceili(video_countdown)
		if video_countdown<=0: revert_video()
	if battle != null and is_instance_valid(battle) and not battle.paused and not battle.ended and mode=="infinite" and wave%10!=0 and battle.elapsed>=25:
		battle.finish(true)
	if not capture_mode.is_empty() and not capture_done and time>(5.0 if capture_mode=="battle" else 1.0):
		capture_done = true
		capture.call_deferred()

func capture() -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://documentation/"+capture_mode+".png")
	await shutdown()

func _input(event: InputEvent) -> void:
	if binding_action.is_empty() and screen!="battle" and ui.navigation_event(event):
		get_viewport().set_input_as_handled()
		return
	if not binding_action.is_empty():
		if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
			binding_action = ""
			show_controls(back)
			get_viewport().set_input_as_handled()
			return
		var b = input.encode(event)
		if b.is_empty(): return
		if b.type == "key" and int(b.code) in [KEY_ESCAPE,KEY_ENTER,KEY_F4]:
			bind_label.text = "Entrada reservada à navegação. Escolha outra tecla."
			return
		var action = binding_action
		binding_action = ""
		var conflict = input.conflict(b,action)
		if not conflict.is_empty():
			var dialog=ConfirmationDialog.new()
			dialog.title="CONFLITO DE CONTROLES"
			dialog.dialog_text="%s já usa %s.\nTrocar preserva um atalho para a outra ação.\nSubstituir remove esse atalho da outra ação." % [Controls.ACTIONS[conflict],Controls.binding_label(b)]
			dialog.ok_button_text="TROCAR"
			dialog.cancel_button_text="CANCELAR"
			dialog.add_button("SUBSTITUIR",false,"replace")
			var apply=func(swap: bool):
				input.resolve_binding(action,b,binding_secondary,swap)
				save_bindings()
				dialog.queue_free()
				show_controls(back)
			dialog.confirmed.connect(func(): apply.call(true))
			dialog.custom_action.connect(func(_choice): apply.call(false))
			dialog.canceled.connect(func(): dialog.queue_free(); show_controls(back))
			add_child(dialog)
			dialog.popup_centered(Vector2i(600,210))
		else:
			input.bind(action,b,binding_secondary)
			save_bindings()
			show_controls(back)
		get_viewport().set_input_as_handled()
		return
	if screen=="splash" and event.is_pressed(): show_main(); return
	if screen!="battle" and event.is_action_pressed("chaos_interact"):
		var focused=get_viewport().gui_get_focus_owner()
		if focused is Button and not focused.disabled:
			focused.pressed.emit()
			get_viewport().set_input_as_handled()
			return
	if battle != null and is_instance_valid(battle):
		if event is InputEventJoypadButton or event is InputEventJoypadMotion: battle.pad_active = true
		elif event is InputEventMouseMotion or event is InputEventKey or event is InputEventMouseButton: battle.pad_active = false
		if event.is_action_pressed("chaos_pause") or event.is_action_pressed("ui_cancel"):
			if screen=="battle": show_pause()
			elif screen=="pause": resume()
			elif screen=="settings": cancel_settings()
			elif screen=="controls" and back.is_valid(): back.call()
			get_viewport().set_input_as_handled()
		if screen=="battle" and event.is_action_pressed("chaos_restart"):
			battle.paused = true
			if state.settings.confirm_restart: confirm("Reiniciar esta batalha?",func(): begin(battle.index,last_options),func(): battle.paused=false)
			else: begin(battle.index,last_options)
	elif event.is_action_pressed("ui_cancel") and screen not in ["main","splash"]:
		if screen=="settings": cancel_settings()
		elif screen=="controls" and back.is_valid(): back.call()
		elif screen=="detail": show_bosses()
		else: show_main()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST: quit_game()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if state.settings.mute_unfocused: audio.muted = true; audio.apply()
		if battle != null and is_instance_valid(battle) and screen=="battle" and not test_mode and capture_mode.is_empty(): show_pause()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN: audio.muted = false; audio.apply()

func joy_connection(_id: int, connected: bool) -> void:
	device_notice="CONTROLE CONECTADO" if connected else "CONTROLE DESCONECTADO · USE O TECLADO"
	device_notice_until=Time.get_ticks_msec()+3500
	if screen=="controls" and binding_action.is_empty(): show_controls(back)
	if battle != null and is_instance_valid(battle) and not connected and battle.pad_active and screen=="battle": show_pause()

func clear_battle() -> void:
	audio.narrative=""
	if is_instance_valid(cinematic):
		remove_child(cinematic)
		cinematic.queue_free()
		cinematic=null
	if host: host.set_meta("shade",false)
	if battle != null and is_instance_valid(battle):
		if not battle.ended and mode not in ["training","custom"] and not test_mode and capture_mode.is_empty():
			state.profile().abandoned+=1
			state.profile().stats.time+=battle.elapsed
			state.save_campaign()
		battle.get_parent().remove_child(battle)
		battle.queue_free()
	battle = null
	if is_instance_valid(world_container):
		remove_child(world_container)
		world_container.queue_free()
	world_container=null
	world_view=null
	if is_instance_valid(hud):
		layer.remove_child(hud)
		hud.queue_free()
	hud=null
	audio.battle = false

func show_splash() -> void:
	screen = "splash"
	ui.clear()
	ui.footer("QUALQUER TECLA PARA PULAR")

func show_main() -> void:
	clear_battle()
	screen = "main"
	ui.clear()
	ui.placed("UM BOSS RUSH DE PRECISÃO",Vector2(64,42),12,Data.CYAN)
	ui.placed("PROJECT",Vector2(58,83),57)
	ui.placed("CHAOS",Vector2(55,139),94,Data.CYAN)
	ui.placed("D O M I N E  O  I M P O S S Í V E L",Vector2(64,254),15,Color("a2b6ca"))
	var v = ui.box(Vector2(64,312),365)
	ui.primary(v,"01    JOGAR                         →",show_play)
	ui.button(v,"02    CONFIGURAÇÕES",func(): show_settings(show_main))
	ui.button(v,"03    CONTROLES",func(): show_controls(show_main))
	ui.button(v,"04    COLEÇÃO & LABORATÓRIO",show_collection)
	ui.button(v,"05    CRÉDITOS",show_credits)
	ui.button(v,"06    SAIR",quit_game)
	var device = "TECLADO + MOUSE" if Input.get_connected_joypads().is_empty() else Input.get_joy_name(Input.get_connected_joypads()[0])
	ui.footer("ALPHA 0.10  •  PT-BR     /     "+device)
	ui.placed("12 ARQUITETOS\nUMA REALIDADE EM COLAPSO",Vector2(735,60),14,Color("8298b1"))
	if not state.save_error.is_empty(): ui.placed(state.save_error,Vector2(60,650),13,Data.PINK)
	elif state.recovered: ui.placed("Save recuperado do backup.",Vector2(60,650),13,Data.GOLD)

func show_play() -> void:
	clear_battle()
	screen = "play"
	ui.clear()
	ui.header("ESCOLHA SEU CONFRONTO","Os doze núcleos aguardam. Cada vitória abre o próximo confronto.")
	var v = ui.box(Vector2(60,168),460)
	var has_save = not state.slots[state.active_slot].is_empty()
	ui.primary(v,"CONTINUAR CAMPANHA",func(): mode="campaign"; show_bosses(),not has_save)
	ui.button(v,"NOVA CAMPANHA / SLOTS",show_slots)
	ui.button(v,"SELECIONAR BOSS",func(): mode="single"; show_bosses())
	ui.button(v,"BOSS RUSH",show_rush,not has_save or state.profile().unlocked<3)
	ui.button(v,"INFINITO · SOBREVIVA ÀS ONDAS",start_infinite,not has_save or state.profile().unlocked<2)
	ui.button(v,"BATALHA PERSONALIZADA",func(): show_custom(false))
	ui.button(v,"TREINAMENTO",func(): show_custom(true))
	ui.button(v,"← VOLTAR",show_main)
	ui.placed("PRIMEIRA VEZ NA GRID?",Vector2(700,494),14,Data.CYAN)
	ui.placed("Pratique livremente o combate híbrido.\nSem dano. Sem consumir seu progresso.",Vector2(700,523),15,Color("8298b1"))
	var demo = ui.box(Vector2(700,581),400)
	ui.button(demo,"TUTORIAL INTERATIVO →",extension.tutorial_menu)
	ui.footer("BOSS RUSH: VENÇA SHIFT  •  INFINITO: VENÇA ORBIT")

func show_slots() -> void:
	screen="slots"
	ui.clear()
	ui.header("REGISTROS DE CONSCIÊNCIA","Três campanhas independentes. Substituir e excluir exigem confirmação.")
	for i in 3:
		var v = ui.box(Vector2(60+i*390,180),355)
		ui.label(v,"SLOT 0%d" % (i+1),23,Data.CYAN)
		var p: Dictionary = state.slots[i]
		if p.is_empty():
			ui.label(v,"NOVA CAMPANHA",18)
			ui.label(v,"Nenhum núcleo recuperado.\n\n\n\n",15,Color("8298b1"))
		else:
			ui.label(v,"%d / 12 NÚCLEOS · %d%% TOTAL" % [p.cores.size(),Progression.completion(p)],18)
			ui.label(v,"Capítulo %d\n%s\n%d min jogados\n%s" % [mini(4,int(p.unlocked)/3+1),Data.DIFFICULTIES[int(p.difficulty)].name,int(maxf(p.session_time,p.stats.time))/60,p.date],15,Color("8298b1"))
			ui.button(v,"CARREGAR",func(): state.active_slot=i; state.difficulty=int(p.difficulty); state.save_campaign(); mode="campaign"; show_bosses())
		ui.primary(v,"CRIAR CAMPANHA",func():
			if p.is_empty(): new_slot(i)
			else: confirm("Substituir a campanha do slot %d?" % (i+1),func(): new_slot(i)))
		if not p.is_empty(): ui.button(v,"EXCLUIR",func(): confirm("Excluir permanentemente o slot %d?" % (i+1),func(): state.slots[i]={}; state.save_campaign(); show_slots()))
	var v = ui.box(Vector2(60,580),300)
	ui.button(v,"← VOLTAR",show_play)

func new_slot(i: int) -> void:
	state.active_slot = i
	state.slots[i] = State.fresh()
	mode = "campaign"
	state.save_campaign()
	show_difficulty(func(): begin(0))

func show_difficulty(next: Callable) -> void:
	screen="difficulty"
	ui.clear()
	ui.header("CALIBRE O IMPOSSÍVEL","Velocidade, intervalos e densidade dos ataques mudam junto com a vida.")
	var grid = GridContainer.new()
	grid.columns = 3
	grid.position = Vector2(60,180)
	grid.size = Vector2(1160,350)
	grid.add_theme_constant_override("h_separation",18)
	grid.add_theme_constant_override("v_separation",18)
	host.add_child(grid)
	for i in 6:
		var d = Data.DIFFICULTIES[i]
		var locked = i>=4 and state.profile().cores.size()<12
		var title = d.name.to_upper()+"\nHP %d  •  BOSS %.1f×\nATAQUES %.2f×  •  DENSIDADE %.2f×" % [d.hp,d.boss,d.speed,d.density]
		if locked: title += "\nVENÇA CHAOS PARA LIBERAR"
		var b = ui.button(grid,title,func(): state.difficulty=i; state.save_campaign(); next.call(),locked)
		b.custom_minimum_size=Vector2(370,160)
	var v = ui.box(Vector2(60,590),300)
	ui.button(v,"← VOLTAR",show_play)

func show_bosses() -> void:
	if mode not in ["campaign","single"]: mode="single"
	clear_battle()
	screen="bosses"
	ui.clear()
	var p = state.profile()
	ui.header("OS ARQUITETOS","%d / 12 núcleos  •  %d fragmentos  •  %s" % [p.cores.size(),p.fragments,Data.DIFFICULTIES[state.difficulty].name])
	for chapter in 4:
		var v = ui.box(Vector2(60+chapter*295,170),275)
		ui.label(v,Data.CHAPTERS[chapter],14,Data.CYAN)
		for j in 3:
			var idx = chapter*3+j
			var data = Data.BOSSES[idx]
			var locked = idx>int(p.unlocked)
			var key = "%d_%d_%d" % [idx,state.difficulty,int(state.settings.assist or state.settings.speed<1)]
			var rec = p.records.get(key,{})
			var status = "DERROTE "+Data.BOSSES[maxi(0,idx-1)].name if locked else ("RECORDE  %s · %.1fs" % [rec.get("rank","—"),rec.get("time",0.0)] if not rec.is_empty() else "PRONTO PARA ENFRENTAR")
			var b = ui.button(v,"%02d   %s\n%s\n%s" % [idx+1,data.name,data.element.to_upper(),status],func(): show_boss_detail(idx),locked)
			b.custom_minimum_size.y = 119
			b.add_theme_font_size_override("font_size",14)
			for style_name in ["normal","hover","pressed","focus","disabled"]:
				var panel=b.get_theme_stylebox(style_name).duplicate()
				panel.content_margin_right=60
				b.add_theme_stylebox_override(style_name,panel)
			var portrait=preload("res://scripts/boss_portrait.gd").new()
			portrait.boss_index=idx
			portrait.locked=locked
			portrait.animate=state.settings.transition_intensity>0
			portrait.position=Vector2(245,52)
			portrait.scale=Vector2.ONE*0.24
			b.add_child(portrait)
	var row = ui.row(ui.box(Vector2(60,598),1160))
	ui.button(row,"← VOLTAR",show_play)
	ui.button(row,"DIFICULDADE",func(): show_difficulty(show_bosses))
	ui.button(row,"EQUIPAMENTOS",show_collection)
	ui.button(row,"BOSSES SECRETOS",show_secrets)
	ui.footer("CONQUISTE OS NÚCLEOS EM ORDEM. TREINAMENTO HÍBRIDO DISPONÍVEL NO MENU JOGAR.")

func show_boss_detail(idx: int) -> void:
	screen="detail"
	ui.clear()
	var d = Data.BOSSES[idx]
	ui.header(d.name+" / "+d.element.to_upper(),d.title)
	var portrait=preload("res://scripts/boss_portrait.gd").new()
	portrait.boss_index=idx
	portrait.animate=state.settings.transition_intensity>0
	portrait.position=Vector2(1100,110)
	portrait.scale=Vector2.ONE*0.65
	host.add_child(portrait)
	var v = ui.scroll(Vector2(60,170),Vector2(620,475))
	ui.label(v,"“"+d.quote+"”",21,Color(d.color))
	var profile=state.profile()
	var key="%d_%d_%d" % [idx,state.difficulty,int(state.settings.assist or state.settings.speed<1)]
	var record=profile.records.get(key,{})
	var counts=Progression.boss_stats(profile,idx)
	ui.label(v,(Data.CHAPTERS[idx/3] if idx<12 else "GUARDIÃO SECRETO")+"\nDificuldade selecionada: "+Data.DIFFICULTIES[state.difficulty].name,16)
	ui.label(v,"Recomendação: Normal após o tutorial; Casual para aprender os padrões.",14)
	ui.label(v,"Melhor nota: %s · Melhor tempo: %s" % [Progression.RANKS[int(profile.best_ranks.get(key,0))] if not record.is_empty() else "—","%.1fs" % record.time if not record.is_empty() else "—"],16,Data.GOLD)
	ui.label(v,"Vitórias: %d · Tentativas: %d · Derrotas: %d\nContagem por boss registrada desde a versão 0.6." % [counts.wins,counts.attempts,counts.losses],14)
	ui.label(v,"Concluído" if idx in profile.cores or idx in profile.secret_wins else "Confronto ainda não vencido",15,Data.CYAN)
	ui.label(v,"\nPADRÕES DESTE CONFRONTO",13,Data.CYAN)
	for a in Library.ATTACKS[idx]: ui.label(v,"FASE %d  ·  %s" % [a.phase,a.display_name],15,Color("a2b6ca"))
	ui.label(v,("\nRECOMPENSA: "+Data.CORE_REWARDS[idx]+" · núcleo + fragmentos" if idx<12 else "\nRECOMPENSA: MEMÓRIA + FRAGMENTOS")+"\n%d fases · %d HP base" % [Library.phases(idx),d.hp],15)
	var actions=ui.box(Vector2(790,190),400)
	ui.primary(actions,"ENFRENTAR →",func(): begin(idx))
	ui.button(actions,"TREINAR SEM DANO",func(): mode="training"; begin(idx,{"training":true}))
	ui.button(actions,"EQUIPAMENTOS",show_collection)
	ui.button(actions,"DIFICULDADE",func(): show_difficulty(func(): show_boss_detail(idx)))
	ui.button(actions,"← SELEÇÃO",show_secrets if idx>=12 else show_bosses)
	ui.label(actions,"%d ataques · %d fases\n\nObserve os avisos.\nUse as janelas de recuperação\npara contra-atacar." % [Library.ATTACKS[idx].size(),Library.phases(idx)],18,Color("8298b1"))

func show_secrets() -> void:
	clear_battle()
	mode="single"
	screen="secrets"
	ui.clear()
	ui.header("ALÉM DOS DOZE","Os guardiões ocultos preservam a origem da Grid. Cumpra as condições para enfrentá-los.")
	for n in 3:
		var idx=[13,14,12][n]
		var d=Data.BOSSES[idx]
		var v=ui.box(Vector2(60+n*390,185),350)
		var unlocked=Progression.unlocked(state.profile(),idx)
		ui.label(v,d.name if unlocked else "SINAL DESCONHECIDO",25,Color(d.color) if unlocked else Color("8298b1"))
		ui.label(v,d.title if unlocked else "MEMÓRIA AINDA SELADA",17)
		var requirement=ui.label(v,"\n"+Progression.secret_requirement(idx)+"\n",17,Color("a2b6ca"))
		requirement.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		if unlocked: ui.label(v,"%d FASES · %d ATAQUES" % [Library.phases(idx),Library.ATTACKS[idx].size()],14,Data.CYAN)
		ui.button(v,"ENFRENTAR →" if unlocked else "SINAL BLOQUEADO",func(): show_boss_detail(idx),not unlocked)
		if idx in state.profile().secret_wins: ui.label(v,"GUARDIÃO SUPERADO",15,Data.GOLD)
	var row=ui.row(ui.box(Vector2(60,590),1160))
	ui.button(row,"← ARQUITETOS",show_bosses)
	ui.button(row,"MEMÓRIAS & FINAIS",show_history)

func show_history() -> void:
	clear_battle()
	screen="history"
	ui.clear()
	var p=state.profile()
	ui.header("ECOS DA GRID","Últimas 100 batalhas. Treinamento e desafios personalizados não entram no histórico.")
	var v=ui.scroll(Vector2(60,170),Vector2(720,420))
	if p.history.is_empty(): ui.label(v,"Nenhuma batalha registrada nesta versão.",18)
	for i in range(p.history.size()-1,-1,-1):
		var e=p.history[i]
		ui.label(v,"%s · %s · %s · %.1fs" % [Data.BOSSES[int(e.boss)].name,"VITÓRIA" if e.won else "DERROTA",e.rank,e.time],17,Data.CYAN if e.won else Data.PINK)
		ui.label(v,"%s · %s%s\nDano %d · Precisão %d%% · Parry %d · Perfect %d" % [e.date,Data.DIFFICULTIES[int(e.difficulty)].name," · ASSISTIDO" if e.assisted else "",e.damage,e.precision*100,e.parries,e.dodges],13,Color("a2b6ca"))
	var r=ui.box(Vector2(830,180),380)
	ui.label(r,"GALERIA DE FINAIS",20,Data.CYAN)
	ui.button(r,"FINAL NORMAL",func(): ending_kind="normal"; show_ending(),11 not in p.cores)
	ui.button(r,"FINAL VERDADEIRO",func(): ending_kind="true"; show_ending(),12 not in p.secret_wins)
	ui.button(r,"FINAL SECRETO",func(): ending_kind="secret"; show_ending(),not (13 in p.secret_wins and 14 in p.secret_wins))
	ui.label(r,"Normal: vencer CHAOS.\nVerdadeiro: vencer TRUE CHAOS.\nSecreto: vencer os dois guardiões.",15,Color("a2b6ca"))
	ui.button(ui.box(Vector2(60,620),360),"← ESTATÍSTICAS",show_stats)

func show_rush() -> void:
	clear_battle()
	screen="rush_setup"
	ui.clear()
	ui.header("SEQUÊNCIA DOS ARQUITETOS","A vida passa entre batalhas com recuperação de 30 HP. Equipamentos do slot são mantidos.")
	var v=ui.box(Vector2(60,180),530)
	ui.primary(v,"RUSH COMPLETO · ORDEM ORIGINAL",func(): start_rush(range(12)),state.profile().cores.size()<12)
	ui.button(v,"RUSH COMPLETO · ORDEM ALEATÓRIA",func():
		var order=range(12)
		order.shuffle()
		start_rush(order),state.profile().cores.size()<12)
	for chapter in 4:
		ui.button(v,Data.CHAPTERS[chapter]+" · 3 BOSSES",func(): start_rush(range(chapter*3,chapter*3+3)),state.profile().unlocked<chapter*3+2)
	ui.button(v,"← VOLTAR",show_play)
	ui.button(v,"ORDEM PERSONALIZADA + SECRETOS",extension.rush_editor)
	ui.label(ui.box(Vector2(700,190),470),"Conquiste os 12 núcleos para\no Rush completo.\n\nTrês vitórias em uma sequência\nconcedem Sem Descanso.\n\nConclua os doze para a\nconquista Sobrevivente.",22,Color("a2b6ca"))

func start_infinite() -> void:
	mode="infinite"
	wave=1
	run_assisted=false
	run_difficulties.clear()
	begin(1)

func start_rush(order: Array) -> void:
	if order.is_empty(): return
	run_assisted=false
	run_difficulties.clear()
	mode="rush"
	rush_order=order.duplicate()
	rush_index=0
	rush_completed=0
	rush_total_time=0
	rush_results.clear()
	begin(int(rush_order[0]))

func begin(idx: int, options: Dictionary = {}) -> void:
	if mode=="campaign" and idx<12 and idx%3==0 and idx/3 not in state.profile().get("seen_chapters",[]) and not state.settings.skip_dialogue and not test_mode and capture_mode.is_empty():
		show_chapter(idx,options)
		return
	last_options = options.duplicate(true)
	clear_battle()
	ui.clear()
	screen="battle"
	battle = Battle.new()
	battle.state=state
	battle.input=input
	battle.audio=audio
	world_container=SubViewportContainer.new()
	add_child(world_container)
	world_view=SubViewport.new()
	world_view.disable_3d=true
	world_view.handle_input_locally=false
	world_container.add_child(world_view)
	world_view.add_child(battle)
	battle.external_hud=true
	hud=preload("res://scripts/hud_layer.gd").new()
	hud.battle=battle
	hud.state=state
	layer.add_child(hud)
	layer.move_child(hud,0)
	configure_world_view()
	if mode=="infinite":
		var rules=preload("res://scripts/run_rules.gd").infinite_wave(wave)
		for key in ["endless","arena","extra_patterns","alternate","phase"]: options[key]=rules[key]
	if mode=="rush":
		options["rush_context"]={"index":rush_index+1,"count":rush_order.size(),"time":rush_total_time,"score":rush_score(false)}
	battle.start(idx,options)
	if state.settings.skip_intro and idx in state.profile().seen_intros:
		battle.intro=0
		battle.stage="recover"
		battle.timer=1
	else: audio.cue("voice")
	if idx not in state.profile().seen_intros: state.profile().seen_intros.append(idx)
	battle.completed.connect(on_complete)
	if mode not in ["training","custom"]:
		state.profile().stats.attempts += 1
		Progression.note_attempt(state.profile(),idx)
		state.save_campaign()
	if mode=="infinite":
		var rules=preload("res://scripts/run_rules.gd").infinite_wave(wave)
		var fraction=battle.boss_hp/battle.boss_max
		battle.boss_max*=rules.hp_scale
		battle.boss_hp=battle.boss_max*fraction
		battle.attack_speed*=rules.speed_scale
		battle.density*=rules.density_scale
		battle.message=("ONDA %02d · SOBREVIVA 25s" if wave%10!=0 else "ONDA %02d · DERROTE O GUARDIÃO") % wave
		battle.message_time=4

func show_pause() -> void:
	if battle==null or battle.ended: return
	battle.paused=true
	host.set_meta("shade",true)
	screen="pause"
	ui.clear()
	var overlay=ColorRect.new()
	overlay.color=Color(0.02,0.04,0.08,0.108)
	overlay.size=Vector2(1280,720)
	host.add_child(overlay)
	ui.placed("REALIDADE EM SUSPENSÃO",Vector2(420,120),24,Data.CYAN)
	var v=ui.box(Vector2(420,193),440)
	ui.primary(v,"CONTINUAR →",resume)
	if mode=="training": ui.button(v,"ENCERRAR E VER DESEMPENHO",func(): battle.finish(true))
	ui.button(v,"REINICIAR",func(): confirm("Reiniciar esta batalha?",func(): begin(battle.index,last_options)))
	ui.button(v,"CONFIGURAÇÕES",func(): show_settings(show_pause))
	ui.button(v,"CONTROLES",func(): show_controls(show_pause))
	ui.button(v,"SELEÇÃO DE BOSS",func(): confirm("Sair e perder esta tentativa?",show_bosses))
	ui.button(v,"MENU PRINCIPAL",func(): confirm("Sair e perder esta tentativa?",show_main))
	ui.label(v,"Dash: "+input.label("dash")+" · Parry: "+input.label("parry")+"\nEspecial: "+input.label("special")+" · Ruptura: "+input.label("rupture"),14,Color("8298b1"))

func resume() -> void:
	host.set_meta("shade",false)
	ui.clear()
	screen="battle"
	battle.paused=false

func on_complete(won: bool) -> void:
	if battle.result_recorded: return
	battle.result_recorded=true
	result_won=won
	if mode in ["rush","infinite"]:
		run_assisted=run_assisted or battle.is_assisted()
		if state.difficulty not in run_difficulties: run_difficulties.append(state.difficulty)
	var record_key="%d_%d_%d" % [battle.index,state.difficulty,int(battle.is_assisted())]
	result_details={"previous":state.profile().records.get(record_key,{}).duplicate(true),"fragments":0,"achievements":[],"new_record":false,"attempt":{}}
	if won and battle.tutorial!=null:
		state.profile()["tutorial_complete"]=true
		state.save_campaign()
	if mode not in ["training","custom"]:
		var p=state.profile()
		var old_achievements=p.achievement_ids.duplicate()
		var old_fragments=p.fragments
		p.stats.time += battle.elapsed
		for key in ["shots","hits","damage","parries","dodges","ruptures","dashes","distance","dealt"]: p.stats[key]+=battle.stats.get(key,0)
		if not won: p.stats.losses+=1
		elif mode!="infinite":
			p.stats.wins+=1
			if battle.index<12 and not battle.index in p.cores:
				p.cores.append(battle.index)
				p.fragments+=150
			p.fragments+=50+state.difficulty*15
			if battle.index<12: p.unlocked=maxi(int(p.unlocked),mini(11,battle.index+1))
			var key="%d_%d_%d" % [battle.index,state.difficulty,int(battle.is_assisted())]
			var old=p.records.get(key,{})
			if old.is_empty() or battle.elapsed<float(old.time):
				p.records[key]={"time":battle.elapsed,"rank":rank(),"damage":battle.stats.damage}
				result_details.new_record=true
		if mode=="infinite":
			p.infinite=maxi(int(p.infinite),wave if won else wave-1)
			preload("res://scripts/run_rules.gd").record(p,"infinite",[],run_difficulties,run_assisted,wave if won else wave-1)
		Progression.record(p,battle,mode,won,rank())
		if p.achievement_ids.size()>old_achievements.size(): audio.cue("unlock")
		if won and mode=="rush":
			rush_results[rush_index]={"damage":battle.stats.damage,"score":preload("res://scripts/scoring.gd").points(battle)}
			rush_completed=rush_results.size()
			if rush_completed>=3: Progression.award(p,46)
		result_details.fragments=p.fragments-old_fragments
		result_details.achievements=p.achievement_ids.filter(func(id): return id not in old_achievements)
		result_details.attempt=p.best_attempts.get(record_key,{})
		state.save_campaign()
	show_results.call_deferred(battle.get_instance_id())

func rank() -> String:
	return preload("res://scripts/scoring.gd").assessment(battle,result_won).rank

func show_results(expected_id: int=0) -> void:
	if not is_instance_valid(battle): return
	if expected_id!=0 and battle.get_instance_id()!=expected_id: return
	screen="results"
	ui.clear()
	var overlay=ColorRect.new()
	overlay.color=Color(0.02,0.04,0.08,0.105)
	overlay.size=Vector2(1280,720)
	host.add_child(overlay)
	var result_effect=preload("res://scripts/result_effect.gd").new()
	result_effect.settings=state.settings
	result_effect.won=result_won
	host.add_child(result_effect)
	var title="NÚCLEO RECUPERADO" if result_won else "SINAL INTERROMPIDO"
	if mode=="infinite": title="ONDA %d CONCLUÍDA" % wave if result_won else "FIM DA SOBREVIVÊNCIA"
	if mode=="training": title="TREINAMENTO CONCLUÍDO"
	ui.header(title,battle.boss.name+"  /  "+Data.DIFFICULTIES[state.difficulty].name.to_upper())
	ui.placed(rank(),Vector2(70,170),110,Data.CYAN if result_won else Data.PINK)
	ui.placed("CLASSIFICAÇÃO",Vector2(73,342),12,Color("8298b1"))
	var info=ui.scroll(Vector2(340,190),Vector2(450,350))
	ui.label(info,"TEMPO                  %.1fs" % battle.elapsed,22)
	ui.label(info,"DANO RECEBIDO          %d" % battle.stats.damage,18)
	ui.label(info,"DANO CAUSADO           %d" % battle.stats.dealt,18)
	ui.label(info,"PARRIES / PERFECT      %d / %d" % [battle.stats.parries,battle.stats.dodges],18)
	ui.label(info,"MAIOR COMBO            %d" % battle.stats.max_combo,18)
	ui.label(info,"PRECISÃO               %d%%" % roundi(100.0*minf(1,float(battle.stats.hits)/maxi(1,battle.stats.shots))),18)
	for category in ["projectile","laser","special"]:
		var count=int(battle.stats.get(category+"_shots",0))
		if count>0: ui.label(info,"%s: %d / %d acertos" % [{"projectile":"Projéteis","laser":"Pulsos de laser","special":"Especiais"}[category],battle.stats.get(category+"_hits",0),count],14)
	ui.label(info,"Reflexões acertadas: %d" % battle.stats.get("reflected_hits",0),14)
	if battle.stats.get("passive_hits",0)>0: ui.label(info,"Acertos de retaliação: %d" % battle.stats.passive_hits,14)
	var evaluation=preload("res://scripts/scoring.gd").assessment(battle,result_won)
	ui.label(info,"Meta desta dificuldade: %.0fs · Avaliação: %.0f/100" % [evaluation.target,evaluation.score],14)
	ui.label(info,"RUPTURAS USADAS         %d" % battle.stats.ruptures,18)
	ui.label(info,"PONTUAÇÃO              %d" % preload("res://scripts/scoring.gd").points(battle),18,Data.GOLD)
	ui.label(info,"FASE ALCANÇADA         %d / %d" % [battle.phase,battle.phase_count],18)
	ui.label(info,"BOSS RESTANTE          %.1f%%" % (battle.boss_hp/battle.boss_max*100),18)
	ui.label(info,"ARMA · "+Data.WEAPONS[state.profile().weapon].name,15,Data.CYAN)
	ui.label(info,"ESPECIAL · "+Data.SPECIALS[state.profile().special],15)
	var passive_names=PackedStringArray()
	for passive in state.profile().passives: passive_names.append(Data.PASSIVES[passive])
	ui.label(info,"PASSIVAS · "+(" / ".join(passive_names) if not passive_names.is_empty() else "Nenhuma"),15)
	if mode in ["training","custom"]:
		var missed=int(battle.stats.get("training_hits",battle.stats.hits_taken))
		var avoided=int(battle.stats.get("avoided",0))+battle.stats.parries+battle.stats.dodges
		ui.label(info,"DESVIOS / CONTATOS      %d / %d" % [avoided,missed],16)
		ui.label(info,"SUCESSO EM AMEAÇAS      %d%%" % (100.0*avoided/maxi(1,avoided+missed)),16)
	var rewards=ui.scroll(Vector2(70,390),Vector2(245,155))
	if not result_details.is_empty():
		if result_details.new_record: ui.label(rewards,"NOVO RECORDE",18,Data.GOLD)
		if not result_details.previous.is_empty(): ui.label(rewards,"Anterior: %.1fs" % result_details.previous.time,15)
		if result_details.fragments>0: ui.label(rewards,"+%d FRAGMENTOS" % result_details.fragments,19,Data.CYAN)
		if not result_won and not result_details.attempt.is_empty(): ui.label(rewards,"Melhor tentativa: %.1f%% restante" % (result_details.attempt.hp*100),15)
		for id in result_details.achievements:
			var notification=ui.label(rewards,"◆ "+Progression.NAMES[id],14,Data.GOLD)
			notification.modulate.a=0
			var reveal=notification.create_tween()
			reveal.tween_property(notification,"modulate:a",1.0,0.35*state.settings.transition_intensity)
	var actions=ui.scroll(Vector2(830,190),Vector2(370,400))
	if result_won and mode=="campaign" and battle.index<11:
		ui.primary(actions,"PRÓXIMO ARQUITETO →",func(): begin(battle.index+1))
	elif result_won and mode=="campaign" and battle.index==11:
		ui.primary(actions,"RESTAURAR THE GRID →",func(): ending_kind="normal"; show_ending())
	elif result_won and battle.index==12 and mode in ["campaign","single"]:
		ui.primary(actions,"REVELAR A VERDADE →",func(): ending_kind="true"; show_ending())
	elif result_won and mode=="rush":
		if rush_index+1<rush_order.size():
			ui.primary(actions,"PRÓXIMO DO RUSH →",func():
				var health=battle.player.hp
				rush_index+=1
				var idx=int(rush_order[rush_index])
				rush_total_time+=battle.elapsed
				begin(idx)
				battle.player.hp=minf(battle.player.max_hp,health+30))
		else:
			state.unlock_achievement("Sobrevivente do Boss Rush")
			var full_rush=true
			for i in 12: full_rush=full_rush and i in rush_order
			if full_rush:
				Progression.award(state.profile(),24)
				var duration=rush_total_time+battle.elapsed
				if state.profile().rush_best<=0 or duration<state.profile().rush_best: state.profile().rush_best=duration
			preload("res://scripts/run_rules.gd").record(state.profile(),"rush",rush_order,run_difficulties,run_assisted,rush_total_time+battle.elapsed,rush_score())
			state.save_campaign()
			ui.label(actions,"RUSH COMPLETO\n%.1f segundos\n%d pontos · %d dano" % [rush_total_time+battle.elapsed,rush_score(),rush_damage()],20,Data.CYAN)
	elif result_won and mode=="infinite":
		ui.primary(actions,"PRÓXIMA ONDA →",next_wave)
	ui.button(actions,"TENTAR NOVAMENTE",func(): begin(battle.index,last_options))
	ui.button(actions,"TREINAR SEM DANO",func(): mode="training"; begin(battle.index,{"training":true}))
	ui.button(actions,"TREINAR FASE "+str(battle.phase),func():
		var boss_id=battle.index
		var phase_id=battle.phase
		mode="training"
		begin(boss_id,{"training":true,"phase":phase_id,"lock_phase":true}))
	ui.button(actions,"ALTERAR DIFICULDADE",func(): show_difficulty(func(): begin(battle.index,last_options)))
	ui.button(actions,"EQUIPAMENTOS",show_collection)
	ui.button(actions,"SELEÇÃO DE BOSS",show_bosses)
	ui.button(actions,"MENU PRINCIPAL",show_main)
	ui.placed("NEX NÃO FALHOU. NEX APRENDEU." if not result_won else "UMA REGRA RECUPERADA. A GRID AINDA RESISTE.",Vector2(70,565),19,Data.CYAN)
	ui.footer("SEM RECOMPENSAS EM TREINAMENTO OU BATALHAS PERSONALIZADAS." if mode in ["training","custom"] else "PROGRESSO SALVO  •  "+state.profile().date)

func next_wave() -> void:
	var hp=battle.player.hp
	var old_max=battle.player.max_hp
	var continue_wave=func(upgrade: int):
		wave+=1
		begin(preload("res://scripts/run_rules.gd").infinite_wave(wave).boss)
		var reward=preload("res://scripts/run_rules.gd").infinite_reward(battle.player.base_max_hp,old_max,hp,upgrade,state.difficulty)
		battle.player.max_hp=reward.max_hp
		battle.player.hp=reward.hp
		if reward.extra_dash:
			battle.player.max_charges+=1
			battle.player.charges=battle.player.max_charges
		if upgrade==2: battle.player.rupture=100
	if wave%5==0:
		ui.clear()
		ui.header("INTERVALO DE RECONSTRUÇÃO","Escolha uma melhoria temporária para esta sequência.")
		var v=ui.box(Vector2(60,200),500)
		ui.button(v,"REPARO · RECUPERE 40 HP",func(): continue_wave.call(0))
		var capped=state.difficulty==5 or old_max>=battle.player.base_max_hp+60
		ui.button(v,"ESTRUTURA · +1 DASH NESTA ONDA" if capped else "ESTRUTURA · +15 HP MÁXIMOS (ATÉ +60)",func(): continue_wave.call(1))
		ui.button(v,"SOBRECARGA · RUPTURA COMPLETA",func(): continue_wave.call(2))
	else: continue_wave.call(-1)

func show_ending() -> void:
	clear_battle()
	ui.clear()
	screen="ending"
	if ending_kind=="true" and state.profile().ending_choice.is_empty():
		ui.header("A GRID AGUARDA SUA ESCOLHA","NEX pode devolver a ordem, liberar os núcleos ou unir as duas possibilidades.")
		var v=ui.box(Vector2(80,260),520)
		for choice in ["RECONSTRUIR A ORDEM","LIBERTAR OS NÚCLEOS","UNIR ORDEM E POSSIBILIDADE"]:
			ui.button(v,choice,func(): state.profile().ending_choice=choice; state.save_campaign(); play_ending())
		return
	play_ending()

func play_ending() -> void:
	if state.settings.skip_dialogue:
		show_ending_summary()
		return
	ui.clear()
	cinematic=preload("res://scripts/cinematic.gd").new()
	cinematic.state=state
	cinematic.audio=audio
	cinematic.kind=ending_kind
	audio.narrative=ending_kind
	audio.beat=0
	add_child(cinematic)
	cinematic.finished.connect(show_ending_summary)
	ui.button(ui.box(Vector2(970,650),250),"PULAR CENA →",show_ending_summary)

func show_ending_summary() -> void:
	clear_battle()
	ui.clear()
	screen="ending"
	var endings={"normal":["A GRID RESPIRA NOVAMENTE","NEX devolve os núcleos ao centro da dimensão.\n\nAs linhas voltam a se conectar, mas restam regiões fragmentadas.\nA restauração é parcial; ainda há ecos fora da ordem.\n\nCHAOS não desapareceu. Tornou-se possibilidade.\n\nPela primeira vez, a ordem pode mudar."],"true":["A ORDEM PODE ESCOLHER","Além de TRUE CHAOS, não havia outro inimigo.\nHavia o primeiro esboço da Grid.\n\nOs Arquitetos criaram NEX para aprender\naquilo que nenhuma lei conseguia prever.\n\nNEX reconstrói a dimensão com uma nova regra:\ntoda consciência pode escolher seu caminho."],"secret":["ANTES DO PRIMEIRO NÚCLEO","NEX PRIME guarda a memória do primeiro ciclo.\nTHE OBSERVER guarda todas as suas escolhas.\n\nJuntos, revelam a origem de NEX:\num fragmento de todos os doze Arquitetos.\n\nA Grid nunca procurou um salvador.\nProcurou alguém capaz de transformá-la."]}
	ui.header(endings[ending_kind][0],"FINAL "+{"normal":"NORMAL","true":"VERDADEIRO","secret":"SECRETO"}[ending_kind])
	var v=ui.scroll(Vector2(60,185),Vector2(650,405))
	ui.label(v,endings[ending_kind][1],23,Color("b7cadd"))
	if ending_kind=="true":
		ui.label(v,"ESCOLHA: "+state.profile().ending_choice,16,Data.GOLD)
		ui.label(v,preload("res://scripts/cinematic.gd").CHOICES.get(state.profile().ending_choice,["",""])[1],15,Data.CYAN)
	ui.label(v,"APARÊNCIA DESBLOQUEADA: "+{"normal":"Jade da reconstrução","true":"Aurora da nova Grid","secret":"Dourado da origem"}[ending_kind],15,Data.GOLD)
	ui.placed("VOCÊ DOMINOU O IMPOSSÍVEL.",Vector2(60,604),22,Data.CYAN)
	ui.primary(ui.box(Vector2(60,650),610),"VOLTAR À GRID",show_main)
	if ending_kind not in state.profile().endings: state.profile().endings.append(ending_kind)
	Progression.refresh(state.profile())
	state.save_campaign()

func confirm(message: String, action: Callable, cancel: Callable = Callable()) -> void:
	var dialog=ConfirmationDialog.new()
	dialog.title="PROJECT CHAOS"
	dialog.dialog_text=message
	dialog.ok_button_text="CONFIRMAR"
	dialog.cancel_button_text="CANCELAR"
	dialog.confirmed.connect(func(): dialog.queue_free(); action.call())
	dialog.canceled.connect(func(): dialog.queue_free(); if cancel.is_valid(): cancel.call())
	add_child(dialog)
	dialog.popup_centered(Vector2i(480,170))

func show_collection(category: String="Tudo") -> void:
	clear_battle()
	screen="collection"
	ui.clear()
	var p=state.profile()
	Progression.refresh(p)
	ui.header("LABORATÓRIO DE NEX","%d fragmentos  /  Armas, especiais e duas passivas. Compras são permanentes neste slot." % p.fragments)
	var categories=ui.row(ui.box(Vector2(60,155),1160))
	for name in ["Tudo","Ataque","Mobilidade","Defesa","Energia","Ruptura","Equipamentos"]: ui.tab(categories,name.to_upper(),func(): show_collection(name),category==name)
	var left=ui.scroll(Vector2(60,215),Vector2(535,380))
	ui.label(left,"ARSENAL" if category in ["Tudo","Ataque","Equipamentos"] else "SUA BUILD",17,Data.CYAN)
	if category not in ["Tudo","Ataque","Equipamentos"]:
		ui.label(left,Data.WEAPONS[p.weapon].name+"
"+Data.SPECIALS[p.special],20)
		for id in p.passives: ui.label(left,Data.PASSIVES[id]+" · "+Data.PASSIVE_DESC[id],16)
		ui.label(left,"Escolha melhorias e passivas na coluna ao lado.
Duas passivas podem ficar ativas ao mesmo tempo.",16)
	for i in Data.WEAPONS.size():
		if category not in ["Tudo","Ataque","Equipamentos"]: continue
		var w=Data.WEAPONS[i]
		var owned=i in p.weapons
		var core_locked=Data.WEAPON_CORE.has(i) and Data.WEAPON_CORE[i] not in p.cores and not owned
		var suffix="EQUIPADA" if i==int(p.weapon) else ("EQUIPAR" if owned else "%d FRAGMENTOS" % w.cost)
		if core_locked: suffix="DERROTE "+Data.BOSSES[Data.WEAPON_CORE[i]].name
		var b=ui.button(left,w.name.to_upper()+"  /  "+suffix+"\n"+w.desc,func():
			var purchased=false
			if i in p.weapons: p.weapon=i
			elif p.fragments>=w.cost:
				p.fragments-=w.cost
				p.weapons.append(i)
				p.weapon=i
				purchased=true
			state.save_campaign()
			show_collection(category)
			if purchased: ui.unlock_notice(w.name),core_locked or (not owned and p.fragments<w.cost))
		b.add_theme_font_size_override("font_size",13)
		ui.label(left,preload("res://scripts/weapon_presentation.gd").details(i),12,Color("8298b1"))
		if i!=int(p.weapon): ui.label(left,preload("res://scripts/upgrade_preview.gd").weapon_compare(Data.WEAPONS[int(p.weapon)],w),12,Color("8298b1"))
	var right=ui.scroll(Vector2(635,215),Vector2(585,380))
	var special_select=ui.select(right,"ESPECIAL · NOVOS PODERES COM NÚCLEOS",Data.SPECIALS,int(p.special),func(i): p.special=i; state.save_campaign(); show_collection(category))
	for i in Data.SPECIALS.size():
		if p.cores.size()<Data.SPECIAL_REQUIREMENTS[i]:
			special_select.set_item_disabled(i,true)
			special_select.set_item_text(i,Data.SPECIALS[i]+" · %d núcleos" % Data.SPECIAL_REQUIREMENTS[i])
	ui.label(right,preload("res://scripts/weapon_presentation.gd").special_details(int(p.special),p),13,Color("8298b1"))
	ui.label(right,"PASSIVAS · MÁXIMO 2",17,Data.CYAN)
	var groups={"Ataque":[2,7,10],"Mobilidade":[1,3,4],"Defesa":[0,5,8,9,12],"Energia":[6,11,14],"Ruptura":[13,15]}
	for i in Data.PASSIVES.size():
		if groups.has(category) and i not in groups[category]: continue
		var locked=p.cores.size()<Data.PASSIVE_REQUIREMENTS[i]
		var toggle=ui.check(right,Data.PASSIVES[i]+"  /  "+(str(Data.PASSIVE_REQUIREMENTS[i])+" núcleos" if locked else Data.PASSIVE_DESC[i]),i in p.passives,func(on):
			if on and p.passives.size()<2: p.passives.append(i)
			elif not on: p.passives.erase(i)
			state.save_campaign()
			show_collection(category))
		toggle.disabled=locked
	ui.label(right,"MELHORIAS PERMANENTES",17,Data.CYAN)
	for upgrade in Data.UPGRADES:
		var branch="Ataque" if upgrade[1].begins_with("ATAQUE") else "Mobilidade" if upgrade[1].begins_with("MOBILIDADE") else "Defesa"
		if category not in ["Tudo",branch] and not (category=="Energia" and upgrade[0] in ["energy_cost","defense_energy"]): continue
		var owned=upgrade[0] in p.upgrades
		ui.label(right,preload("res://scripts/upgrade_preview.gd").describe(upgrade[0],owned),12,Data.CYAN)
		var prerequisite=(upgrade[3].is_empty() or upgrade[3] in p.upgrades) and (upgrade[0]!="dash" or 1 in p.cores)
		ui.button(right,upgrade[1]+("  ✓" if owned else "  /  %d F" % upgrade[2])+("" if prerequisite else " · requer "+("ORBIT" if upgrade[0]=="dash" else upgrade[3])),func():
			var purchased=false
			if not upgrade[0] in p.upgrades and p.fragments>=upgrade[2]:
				p.fragments-=upgrade[2]
				p.upgrades.append(upgrade[0])
				Progression.refresh(p)
				state.save_campaign()
				purchased=true
			show_collection(category)
			if purchased: ui.unlock_notice(upgrade[1]),owned or p.fragments<upgrade[2] or not prerequisite)
	var row=ui.row(ui.box(Vector2(60,615),1160))
	ui.button(row,"← MENU",show_main)
	ui.button(row,"SELEÇÃO DE BOSS",func(): mode="campaign"; show_bosses())
	ui.button(row,"ESTATÍSTICAS & CONQUISTAS",show_stats)
	ui.button(row,"ARQUIVO & ÁRVORES",extension.encyclopedia)
	ui.footer("8 ESPECIAIS  •  16 PASSIVAS  •  3 ÁRVORES / 17 MELHORIAS")

func show_stats() -> void:
	screen="stats"
	ui.clear()
	var p=state.profile()
	ui.header("MEMÓRIA DA GRID","Registros deste slot. Recordes com assistência são separados dos recordes padrão.")
	var v=ui.scroll(Vector2(60,180),Vector2(540,440))
	var completion=Progression.completion(p)
	for pair in [["Conclusão",str(completion)+"%"],["Tempo total",str(int(p.session_time)/60)+" min"],["Batalhas",p.stats.attempts],["Vitórias",p.stats.wins],["Derrotas",p.stats.losses],["Abandonos",p.abandoned],["Bosses vencidos",p.cores.size()+p.secret_wins.size()],["Bosses sem dano",p.perfect_bosses.size()],["Tiros",p.stats.shots],["Acertos",p.stats.hits],["Precisão média",str(roundi(minf(1,p.stats.hits/maxf(1,p.stats.shots))*100))+"%"],["Dano causado",int(p.stats.dealt)],["Dano recebido",int(p.stats.damage)],["Parries",p.stats.parries],["Perfect Dodges",p.stats.dodges],["Rupturas",p.stats.ruptures],["Dashes",p.stats.dashes],["Distância",str(int(p.stats.distance))+" unidades"],["Melhor Rush",("—" if p.rush_best<=0 else "%.1fs" % p.rush_best)],["Recorde infinito",p.infinite]]:
		ui.label(v,"%s   /   %s" % pair,18)
	ui.label(v,"RECORDES DE SEQUÊNCIA · POR REGRAS",18,Data.CYAN)
	for record in p.run_records.values():
		var levels=PackedStringArray()
		for level in record.difficulties: levels.append(Data.DIFFICULTIES[int(level)].name)
		ui.label(v,("Rush · %d confrontos · %.1fs" % [record.order.size(),record.value] if record.kind=="rush" else "Infinito · onda %d" % record.value)+"\n"+" / ".join(levels)+(" · assistido" if record.assisted else " · padrão"),14)
	ui.label(v,"Recordes anteriores à 0.6 mantidos no resumo; regras antigas não foram inferidas.",12)
	var r=ui.scroll(Vector2(640,180),Vector2(560,390))
	ui.label(r,"CONQUISTAS REGISTRADAS",18,Data.CYAN)
	Progression.refresh(p)
	ui.label(r,"%d / 60" % p.achievement_ids.size(),20,Data.CYAN)
	for i in 60:
		ui.label(r,("◆  " if i in p.achievement_ids else "◇  ")+(Progression.NAMES[i] if i not in [33,34,35,36,37] or i in p.achievement_ids else "Conquista secreta"),16,Data.CYAN if i in p.achievement_ids else Color("8298b1"))
		ui.label(r,Progression.REQUIREMENTS[i] if i not in [33,34,35,36,37] or i in p.achievement_ids else "Explore a Grid para revelar esta memória.",12,Color("8298b1"))
	var bottom=ui.box(Vector2(640,600),350)
	ui.button(bottom,"HISTÓRICO & FINAIS",show_history)
	ui.button(bottom,"← LABORATÓRIO",show_collection)

func show_settings(return_to: Callable, preserve: bool = false) -> void:
	host.set_meta("shade",is_instance_valid(battle))
	back=return_to
	if not preserve: settings_before=state.settings.duplicate(true)
	settings_menu.show_page()

func apply_settings() -> void:
	preload("res://scripts/settings_manager.gd").apply(self,false)
	if state.settings.display_mode!=settings_before.display_mode or state.settings.resolution!=settings_before.resolution:
		video_previous=settings_before.duplicate(true)
		state.apply_video()
		video_countdown=12
		video_dialog=ConfirmationDialog.new()
		video_dialog.title="Confirmar vídeo"
		video_dialog.ok_button_text="MANTER"
		video_dialog.cancel_button_text="REVERTER"
		video_dialog.confirmed.connect(func():
			video_countdown=0
			video_dialog.queue_free()
			state.save_settings()
			back.call())
		video_dialog.canceled.connect(revert_video)
		add_child(video_dialog)
		video_dialog.popup_centered(Vector2i(470,180))
	else:
		state.apply_video()
		state.save_settings()
		back.call()

func revert_video() -> void:
	video_countdown=0
	for key in ["display_mode","resolution","fullscreen"]: state.settings[key]=video_previous[key]
	state.apply_video()
	if is_instance_valid(video_dialog): video_dialog.queue_free()
	show_settings(back,true)

func cancel_settings() -> void:
	state.settings=settings_before.duplicate(true)
	configure_world_view()
	audio.apply()
	state.apply_video()
	back.call()

func configure_world_view() -> void:
	if not is_instance_valid(world_view): return
	var scale_factor=float(state.settings.render_scale)*[1.0,1.25,1.5,2.0][int(state.settings.msaa)]
	world_view.size=Vector2i(Vector2(1280,720)*scale_factor)
	world_view.canvas_transform=Transform2D.IDENTITY.scaled(Vector2.ONE*scale_factor)
	world_view.msaa_2d=Viewport.MSAA_DISABLED
	world_container.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	world_container.scale=Vector2.ONE/scale_factor

func show_controls(return_to: Callable) -> void:
	host.set_meta("shade",is_instance_valid(battle))
	back=return_to
	screen="controls"
	ui.clear()
	ui.header("CONTROLES","Clique em uma ação e pressione a nova entrada. Escape cancela a captura; conflitos pedem confirmação.")
	var list=ui.scroll(Vector2(60,165),Vector2(720,430))
	for a in Controls.ACTIONS:
		var row=ui.row(list)
		ui.button(row,Controls.ACTIONS[a]+"   /   "+input.label(a),func():
			binding_action=a
			binding_secondary=false
			bind_label.text="PRESSIONE A NOVA TECLA, MOUSE OU BOTÃO DO CONTROLE")
		var plus=ui.button(row,"+ 2º",func():
			binding_action=a
			binding_secondary=true
			bind_label.text="PRESSIONE O SEGUNDO ATALHO DE TECLADO / MOUSE")
		plus.size_flags_horizontal=Control.SIZE_SHRINK_END
		plus.custom_minimum_size=Vector2(100,42)
		plus.autowrap_mode=TextServer.AUTOWRAP_OFF
	var info=ui.scroll(Vector2(830,180),Vector2(380,420))
	ui.label(info,"TECLADO + MOUSE",18,Data.CYAN)
	ui.label(info,input.help_text("desktop"),14)
	ui.label(info,"CONTROLE",17,Data.CYAN)
	ui.label(info,input.help_text("pad",state.settings),14)
	bind_label=ui.placed("Dois atalhos de teclado/mouse e um botão de gamepad por ação.",Vector2(60,607),14,Data.GOLD)
	var row=ui.row(ui.box(Vector2(60,642),720))
	ui.button(row,"← VOLTAR",func(): binding_action=""; back.call())
	ui.button(row,"RESTAURAR PADRÕES",func(): confirm("Restaurar todos os controles?",func(): input.setup(); save_bindings(false); show_controls(back)))

func save_bindings(custom: bool=true) -> void:
	state.settings.aim_mode=Controls.profile_mode(state.settings) if custom else 0
	state.settings.input_preset=4 if custom else 0
	state.settings.bindings=input.bindings.duplicate(true)
	state.save_settings()

func show_custom(training: bool) -> void:
	clear_battle()
	mode="training" if training else "custom"
	screen="custom"
	ui.clear()
	ui.header("TREINAMENTO" if training else "BATALHA PERSONALIZADA","Experimente fases e padrões. Este modo não concede núcleos, fragmentos ou recordes competitivos.")
	var left=ui.scroll(Vector2(60,170),Vector2(530,420))
	left.add_theme_constant_override("separation",6)
	var names: Array=[]
	var unlocked=maxi(2,int(state.profile().unlocked)) if training else int(state.profile().unlocked)
	var available=range(unlocked+1)
	for i in range(12,15):
		if Progression.unlocked(state.profile(),i): available.append(i)
	if custom_boss not in available: custom_boss=0
	for i in available: names.append(Data.BOSSES[i].name)
	ui.select(left,"Arquiteto",names,available.find(custom_boss),func(i): custom_boss=available[i]; custom_phase=1; custom_pattern=""; show_custom(training))
	var phases=[]
	for i in Library.phases(custom_boss): phases.append("Fase "+str(i+1))
	custom_phase=clampi(custom_phase,1,phases.size())
	ui.select(left,"Fase inicial",phases,custom_phase-1,func(i): custom_phase=i+1; custom_pattern=""; show_custom(training))
	var patterns: Array=["Sequência completa"]
	var attacks=Library.for_phase(custom_boss,custom_phase)
	var keys=[""]
	for a in attacks:
		patterns.append(a.display_name)
		keys.append(a.identifier)
	ui.select(left,"Ataque para repetir",patterns,maxi(0,keys.find(custom_pattern)),func(i): custom_pattern=keys[i])
	ui.slider(left,"Velocidade",custom_speed,0.5,1.5,0.05,func(v): custom_speed=v)
	ui.select(left,"HP do jogador",["50","100","150","250"],maxi(0,[50,100,150,250].find(custom_hp)),func(i): custom_hp=[50,100,150,250][i])
	ui.select(left,"HP do boss",["50%","100%","150%","200%"],maxi(0,[0.5,1.0,1.5,2.0].find(custom_scale)),func(i): custom_scale=[0.5,1.0,1.5,2.0][i])
	ui.check(left,"Invulnerabilidade",training_invulnerable if training else custom_invulnerable,func(v):
		if training: training_invulnerable=v
		else: custom_invulnerable=v)
	ui.check(left,"Mostrar trajetórias dos projéteis",custom_trajectories,func(v): custom_trajectories=v)
	ui.select(left,"Dificuldade",Data.DIFFICULTIES.map(func(d): return d.name),state.difficulty,func(i): state.difficulty=i)
	ui.select(left,"Preset",["Preset 1","Preset 2","Preset 3","Preset 4","Preset 5"],preset_slot,func(i): preset_slot=i)
	ui.button(left,"REGRAS AVANÇADAS",extension.custom_advanced)
	ui.check(left,"Repetir combate ao vencer",custom_extra.get("repeat",false),func(v): custom_extra["repeat"]=v)
	ui.button(left,"RESTAURAR DESAFIO PADRÃO",func():
		custom_extra=preload("res://scripts/challenge.gd").defaults()
		custom_phase=1
		custom_speed=1
		custom_hp=100
		custom_scale=1
		custom_pattern=""
		custom_invulnerable=false
		training_invulnerable=true
		show_custom(training))
	var right=ui.box(Vector2(690,180),490)
	ui.label(right,"APRENDA A LER A GRID",21,Data.CYAN)
	ui.label(right,"1. Avisos dourados antecipam perigos.\n\n2. Projéteis com + podem ser rebatidos.\n   Pressione parry quando estiverem perto.\n\n3. Dash oferece 0,12s de invulnerabilidade.\n   Passar rente a um tiro pode gerar PERFECT.\n\n4. Ruptura limpa projéteis e atinge o boss.\n\n5. SHIFT muda a arena entre fases.\n   Na terceira fase, a gravidade sobe.\n\n6. Assistência de mira está nas configurações.",16,Color("a2b6ca"))
	var row=ui.row(ui.box(Vector2(60,613),1160))
	ui.primary(row,"INICIAR →",func():
		var options=preload("res://scripts/challenge.gd").clean(custom_extra)
		options.merge({"training":training_invulnerable if training else custom_invulnerable,"practice":training,"phase":custom_phase,"speed":custom_speed,"hp_scale":custom_scale,"player_hp":custom_hp,"pattern":custom_pattern,"hitboxes":custom_extra.hitboxes,"trajectories":custom_trajectories,"lock_phase":not custom_pattern.is_empty()},true)
		begin(custom_boss,options))
	ui.button(row,"SALVAR PRESET",save_preset)
	ui.button(row,"CARREGAR PRESET",func(): load_preset(); show_custom(training))
	ui.button(row,"← VOLTAR",show_play)

func save_preset() -> void:
	state.write_json("preset_"+str(preset_slot),{"boss":custom_boss,"phase":custom_phase,"speed":custom_speed,"hp":custom_hp,"scale":custom_scale,"pattern":custom_pattern,"invulnerable":custom_invulnerable,"trajectories":custom_trajectories,"training_invulnerable":training_invulnerable,"extra":custom_extra,"difficulty":state.difficulty})
	ui.footer("PRESET SALVO")

func load_preset() -> void:
	var p=state.read_json("preset_"+str(preset_slot))
	if p==null and preset_slot==0: p=state.read_json("preset")
	if not p is Dictionary: return
	custom_boss=clampi(int(p.get("boss",0)),0,14)
	custom_phase=clampi(int(p.get("phase",1)),1,Library.phases(custom_boss))
	custom_speed=clampf(float(p.get("speed",1)),0.5,1.5)
	custom_hp=clampi(int(p.get("hp",100)),1,250)
	custom_scale=clampf(float(p.get("scale",1)),0.5,2)
	custom_pattern=str(p.get("pattern",""))
	custom_extra=preload("res://scripts/challenge.gd").clean(p.get("extra",{}))
	state.difficulty=clampi(int(p.get("difficulty",state.difficulty)),0,5)
	custom_invulnerable=bool(p.get("invulnerable",false))
	training_invulnerable=bool(p.get("training_invulnerable",true))
	custom_trajectories=bool(p.get("trajectories",false))
	if Library.find_attack(custom_boss,custom_pattern)==null: custom_pattern=""

func show_credits() -> void:
	screen="credits"
	ui.clear()
	ui.header("PROJECT CHAOS","DOMINE O IMPOSSÍVEL  /  ALPHA 0.10")
	var v=ui.box(Vector2(60,190),650)
	ui.label(v,"Conceito e direção: documento fornecido por Thiago.\nImplementação: Codex, em Godot 4.5.1.\n\nGeometria, efeitos e áudio sintetizados para este projeto.\nNenhuma música ou arte de outros jogos foi utilizada.\nGodot Engine: licença MIT; veja LICENSE-GODOT.txt.\n\nAlpha 0.10: 15 bosses, 180 ataques compostos,\n80 comportamentos, 8 especiais e 16 passivas.\n60 conquistas e três finais narrativos.\n\nO escopo completo do GDD segue em desenvolvimento.\nConsulte STATUS.md para limites e pendências.",18,Color("a2b6ca"))
	ui.primary(v,"← MENU PRINCIPAL",show_main)

func capture_all() -> void:
	for entry in [["selection","show_bosses"],["collection","show_collection"],["custom","show_custom"],["settings","show_settings"],["controls","show_controls"],["secrets","show_secrets"],["history","show_history"],["rush","show_rush"]]:
		if entry[1]=="show_custom": show_custom(true)
		elif entry[1] in ["show_settings","show_controls"]: call(entry[1],show_main)
		else: call(entry[1])
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://documentation/"+entry[0]+".png")
	mode="training"
	begin(12,{"training":true,"phase":6,"pattern":"b12_a05","lock_phase":true})
	battle.intro=0
	battle.stage="recover"
	battle.timer=0
	Input.action_press("chaos_fire")
	state.settings.assist=true
	for i in 210: await get_tree().physics_frame
	Input.action_release("chaos_fire")
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://documentation/combat.png")
	show_pause()
	show_settings(show_pause)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://documentation/paused-settings.png")
	await shutdown()

func quit_game() -> void:
	clear_battle()
	state.save_campaign()
	await shutdown()

func capture_features() -> void:
	for method in ["tutorial_menu","custom_advanced","rush_editor","encyclopedia","skill_tree"]:
		extension.call(method)
		await snapshot(method)
	for category in 7:
		extension.encyclopedia(category)
		await snapshot("archive_"+str(category))
	extension.boss_page(0)
	await snapshot("boss_page")
	state.settings.ui_scale=0.10
	show_collection()
	await snapshot("small_interface")
	state.settings.ui_scale=1.0
	mode="single"
	begin(0,{"training":true})
	battle.intro=0
	battle.elapsed=92.5
	battle.stats.shots=100
	battle.stats.hits=84
	battle.stats.parries=6
	battle.stats.dodges=4
	battle.stats.max_combo=24
	battle.stats.dealt=battle.boss_max
	battle.boss_hp=0
	battle.ended=true
	battle.stage="victory"
	on_complete(true)
	await snapshot("results_full")
	for i in settings_menu.NAMES.size():
		settings_menu.tab=i
		show_settings(show_main)
		await snapshot("settings_"+str(i))
	mode="training"
	begin(0,{"training":true,"tutorial":0,"hp_scale":100,"lock_phase":true})
	await snapshot("tutorial")
	state.settings.render_scale=0.5
	begin(3,{"training":true,"phase":3,"pattern":"b03_a09","lock_phase":true})
	battle.intro=0
	battle.stage="recover"
	battle.timer=0
	for i in 210: await get_tree().physics_frame
	await snapshot("prism_mirrors")
	state.settings.render_scale=1
	ending_kind="normal"
	show_ending()
	cinematic._process(12)
	await snapshot("cinematic")
	ending_kind="true"
	state.profile().ending_choice="UNIR ORDEM E POSSIBILIDADE"
	show_ending()
	cinematic._process(17)
	await snapshot("cinematic_true")
	show_ending_summary()
	await snapshot("ending_summary")
	state.settings.text_scale=1.2
	settings_menu.tab=4
	show_settings(show_main)
	await snapshot("large_text_settings")
	begin(0,{"training":true,"tutorial":0,"hp_scale":100,"lock_phase":true})
	await snapshot("large_text_tutorial")
	await shutdown()

func snapshot(name: String) -> void:
	ui.update(1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://documentation/"+name+".png")

func show_chapter(idx: int,options: Dictionary={}) -> void:
	clear_battle()
	ui.clear()
	screen="chapter"
	var chapter=idx/3
	ui.header(Data.CHAPTERS[chapter],"THE GRID · REGISTRO DE CONSCIÊNCIA")
	cinematic=preload("res://scripts/chapter_scene.gd").new()
	cinematic.state=state
	cinematic.chapter=chapter
	add_child(cinematic)
	var proceed=func():
		if not state.profile().has("seen_chapters"): state.profile().seen_chapters=[]
		if chapter not in state.profile().seen_chapters: state.profile().seen_chapters.append(chapter)
		state.save_campaign()
		begin(idx,options)
	cinematic.finished.connect(proceed)
	ui.primary(ui.box(Vector2(65,620),420),"ENTRAR NO CAPÍTULO →",proceed)
	if state.settings.loading_tips: ui.label(ui.box(Vector2(65,525),750),["Parry funciona nos projéteis com +. Observe a forma, além da cor.","Dash protege por um instante. Não atravesse um laser longo sem planejar.","Um aviso marca o perigo antes de ele causar dano. Procure a próxima saída.","Ruptura limpa projéteis, mas não cancela lasers. Use a janela de recuperação."][chapter],15,Data.GOLD)
	audio.cue("voice")

func capture_bosses() -> void:
	state.settings=State.defaults()
	mode="training"
	for entry in [[0,2,4],[1,3,8],[2,1,1],[3,2,4],[4,3,11],[5,2,4],[6,3,10],[7,2,4],[8,3,8],[9,2,4],[10,3,8],[11,5,29],[12,6,5],[13,2,2],[14,2,3]]:
		var key="b%02d_a%02d" % [entry[0],entry[2]]
		begin(entry[0],{"training":true,"phase":entry[1],"pattern":key,"lock_phase":true})
		battle.intro=0
		battle.stage="recover"
		battle.timer=0
		for i in 155: await get_tree().physics_frame
		await snapshot("boss_%02d" % entry[0])
	begin(9,{"training":true,"phase":3,"lock_phase":true})
	battle.intro=0
	battle.transition=0.10
	battle.paused=true
	await snapshot("eclipse_fusion")
	clear_battle()
	await get_tree().process_frame
	await shutdown()

func rush_score(include_current: bool=true) -> int:
	var total=0
	for idx in rush_results:
		if include_current or idx<rush_index: total+=int(rush_results[idx].score)
	return total

func rush_damage() -> int:
	var total=0
	for entry in rush_results.values(): total+=int(entry.damage)
	return total

func shutdown() -> void:
	audio.shutdown()
	clear_battle()
	ui.clear()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit()

func capture_completion() -> void:
	state.settings=State.defaults()
	input.setup()
	state.slots=[State.fresh(),{},{}]
	state.active_slot=0
	state.profile().unlocked=3
	state.profile().cores=[0,1,2]
	mode="single"
	show_bosses()
	await snapshot("selection-0.10")
	state.settings.text_scale=1.2
	show_boss_detail(3)
	await snapshot("boss-detail-large-0.10")
	state.settings=State.defaults()
	show_controls(show_main)
	await snapshot("controls-0.10")
	state.settings.text_scale=1.2
	show_controls(show_main)
	await snapshot("controls-large-0.10")
	show_settings(show_main)
	settings_menu.tab=5
	settings_menu.show_page()
	await snapshot("devices-0.10")
	state.settings=State.defaults()
	mode="training"
	begin(7,{"training":true,"phase":2,"trajectories":true,"pattern":"b07_a04"})
	battle.intro=0
	battle.stage="recover"
	battle.timer=0
	for i in 130: await get_tree().physics_frame
	await snapshot("branch-training-0.10")
	state.difficulty=4
	begin(3,{"training":true,"phase":2,"pattern":"b03_a05"})
	battle.intro=0
	battle.stage="recover"
	battle.timer=0
	for i in 170: await get_tree().physics_frame
	await snapshot("master-prism-0.10")
	await shutdown()

func capture_revision10() -> void:
	state.settings=State.defaults()
	state.settings.text_scale=1.2
	state.settings.input_preset=1
	state.slots=[State.fresh(),{},{}]
	state.active_slot=0
	input.setup()
	input.bind("parry",{"type":"key","code":KEY_P})
	mode="training"
	begin(0,{"training":true,"tutorial":6})
	battle.set_physics_process(false)
	await snapshot("tutorial-remapped-0.10")
	begin(12,{"training":true,"phase":6,"lock_phase":true})
	battle.set_physics_process(false)
	battle.intro=0
	battle.stage="attack"
	battle.camera_offset=Vector2(-60,0)
	battle.view_zoom=1.1
	battle.player.p=Vector2(640,380)
	battle.clear_bullets()
	for i in 12:
		var shot=battle.add_bullet(Vector2(80,180+i*34),Vector2.RIGHT*150,"triangle",i%3==0)
		shot.age=1
	await snapshot("offscreen-camera-0.10")
	await shutdown()

func capture_release() -> void:
	state.settings=State.defaults()
	input.setup()
	state.slots=[State.fresh(),{},{}]
	state.active_slot=0
	show_main()
	await snapshot("release-menu-0.10")
	var preview=preload("res://tests/weapon_preview.gd").new()
	layer.add_child(preview)
	await snapshot("release-weapon-shapes-0.10")
	preview.queue_free()
	state.settings.text_scale=1.2
	show_settings(show_main)
	settings_menu.tab=5
	settings_menu.show_page()
	await snapshot("release-devices-large-0.10")
	show_controls(show_main)
	await snapshot("release-controls-large-0.10")
	show_collection()
	await snapshot("release-arsenal-large-0.10")
	ui.unlock_notice("MOBILIDADE · Pulo duplo")
	await snapshot("release-unlock-large-0.10")
	mode="single"
	begin(0)
	battle.set_physics_process(false)
	battle.intro=0
	battle.elapsed=128
	battle.stats.shots=180
	battle.stats.hits=137
	battle.stats.projectile_shots=180
	battle.stats.projectile_hits=137
	battle.stats.max_combo=32
	battle.damage_boss(999999)
	await get_tree().process_frame
	show_results()
	await snapshot("release-results-large-0.10")
	for final_kind in ["normal","true","secret"]:
		ending_kind=final_kind
		state.profile().ending_choice="UNIR ORDEM E POSSIBILIDADE"
		show_ending()
		cinematic._process(12)
		cinematic.set_process(false)
		await snapshot("release-ending-"+final_kind+"-0.10")
	state.settings=State.defaults()
	state.difficulty=4
	mode="training"
	begin(0,{"training":true,"phase":2,"pattern":"b00_a06","lock_phase":true})
	battle.intro=0
	battle.stage="recover"
	battle.timer=0
	for frame in 150: await get_tree().physics_frame
	await snapshot("release-master-axiom-0.10")
	await shutdown()
