extends RefCounted
var app
var tab=0
const NAMES=["ÁUDIO","VÍDEO","GRÁFICOS","JOGABILIDADE","ACESSIBILIDADE","DISPOSITIVOS","IDIOMA"]

func show_page() -> void:
	app.screen="settings"
	app.ui.clear()
	app.ui.header("CONFIGURE SUA GRID","Aplique para guardar. Cancelar restaura os valores anteriores; vídeo tem confirmação temporária.")
	var tabs=app.ui.row(app.ui.box(Vector2(60,155),1160))
	for i in NAMES.size(): app.ui.tab(tabs,NAMES[i],func(): tab=i; show_page(),tab==i)
	var left=app.ui.scroll(Vector2(60,220),Vector2(550,350))
	var right=app.ui.scroll(Vector2(650,220),Vector2(570,350))
	var s=app.state.settings
	match tab:
		0:
			for pair in [["master","Geral"],["music","Música"],["sfx","Efeitos"],["ui","Interface"],["ambient","Ambiente"],["dialogue","Sons narrativos"]]:
				app.ui.slider(left,pair[1],s[pair[0]],0,1,0.01,func(v): s[pair[0]]=v; app.audio.apply())
			for pair in [["mute","Silenciar jogo"],["mute_unfocused","Silenciar sem foco"],["stereo","Reprodução estéreo"],["sensitive_audio","Áudio suave"],["limiter","Limitar picos"],["reduce_repeat","Reduzir sons repetitivos"]]: toggle(right,pair,true)
			app.ui.slider(right,"Intensidade dos graves",s.bass,0,1,0.05,func(v): s.bass=v; app.audio.apply())
			app.ui.button(right,"TESTAR ÁUDIO",func(): app.audio.cue("parry"))
		1:
			if OS.has_feature("web"):
				app.ui.label(left,"A tela acompanha o tamanho do navegador.\nUse TELA CHEIA na página para ampliar.\nA sincronização é controlada pelo navegador.",16)
			else:
				app.ui.select(left,"Exibição",["Janela","Tela cheia sem bordas","Tela cheia exclusiva"],s.display_mode,func(i): s.display_mode=i; s.fullscreen=i>0)
				var sizes=preload("res://scripts/preferences.gd").resolutions()
				app.ui.select(left,"Dimensões da janela",sizes.map(func(v): return "%d × %d" % [v.x,v.y]),clampi(s.resolution,0,sizes.size()-1),func(i): s.resolution=i)
				app.ui.label(left,"Tela cheia usa a resolução atual do monitor.\nAs dimensões acima são limitadas ao tamanho da tela.",14)
			var rates=[30,60,75,120,144,165,240,0]
			app.ui.select(right,"Limite de quadros",["30","60","75","120","144","165","240","Ilimitado"],maxi(0,rates.find(int(s.fps))),func(i): s.fps=rates[i])
			if not OS.has_feature("web"): toggle(right,["vsync","Sincronização vertical"])
			app.ui.select(right,"Suavização do combate",["Nativa","SSAA 1,25×","SSAA 1,5×","SSAA 2×"],s.msaa,func(i): s.msaa=i)
			var scales=[0.5,0.65,0.75,0.85,1.0]
			app.ui.select(right,"Resolução interna do combate",["50%","65%","75%","85%","100%"],maxi(0,scales.find(s.render_scale)),func(i): s.render_scale=scales[i])
		2:
			app.ui.select(left,"Qualidade",["Ultrabaixo","Baixo","Médio","Alto","Ultra","Personalizado"],s.graphics_preset,func(i): preload("res://scripts/preferences.gd").preset(s,i); show_page())
			for pair in [["particles","Partículas e explosões"],["trails","Comprimento dos rastros"],["neon","Brilho neon"],["background","Complexidade do fundo"],["decorations","Fragmentos decorativos"],["post_fx","Ondulação visual"],["impact_fx","Impactos"],["explosion_fx","Explosões"],["effect_opacity","Opacidade de efeitos decorativos"]]:
				app.ui.slider(left if pair[0] in ["particles","trails","neon"] else right,pair[1],s[pair[0]],0,1,0.05,func(v): s[pair[0]]=v; s.graphics_preset=5)
			app.ui.slider(right,"Intensidade das transições",s.transition_intensity,0,1,0.1,func(v): s.transition_intensity=v)
			app.ui.slider(right,"Tremor de câmera",s.shake,0,1,0.05,func(v): s.shake=v)
			app.ui.label(right,"Os avisos e perigos continuam visíveis\nem qualquer qualidade. Colisões não mudam.",15)
		3:
			for pair in [["damage_numbers","Números de dano"],["health_bars","Barras de vida"],["parry_info","Avisos de parry"],["dodge_info","Avisos de Perfect Dodge"],["show_combo","Contador de combo"],["show_crosshair","Mostrar mira"],["simple_hud","HUD simplificada"]]: toggle(left,pair)
			for pair in [["skip_intro","Pular introduções já vistas"],["skip_dialogue","Pular cenas narrativas"],["confirm_restart","Confirmar reinício"],["assist","Assistência de mira"],["toggle_fire","Pressionar para alternar disparo"],["dash_aim","Dash sempre na direção da mira"]]: toggle(right,pair)
			app.ui.slider(right,"Movimento suave da câmera",s.camera_motion,0,1,0.1,func(v): s.camera_motion=v)
			for pair in [["camera_zoom","Enquadramento de eventos e bosses grandes"],["offscreen_warnings","Avisar ataques fora da arena"],["contextual_hints","Dicas contextuais de combate"],["loading_tips","Dicas nas transições"]]: toggle(right,pair)
			app.ui.select(left,"Cor da mira",["Cor de NEX","Branco","Dourado","Rosa"],s.crosshair_color,func(i): s.crosshair_color=i)
		4:
			for pair in [["reduced_flash","Reduzir flashes"],["contrast","Contraste elevado"],["subtitles","Legendas narrativas"],["assist","Mira assistida"]]: toggle(left,pair)
			app.ui.select(left,"Cores dos perigos",["Rosa / dourado","Vermelho / azul","Violeta / amarelo"],s.color_profile,func(i): s.color_profile=i)
			app.ui.slider(left,"Tamanho da mira",s.crosshair,0.75,2,0.25,func(v): s.crosshair=v)
			app.ui.slider(right,"Tamanho do texto",s.text_scale,0.85,1.2,0.05,func(v): s.text_scale=v)
			app.ui.select(right,"Tamanho dos menus",["80%","85%","90%","95%","100%"],clampi(roundi((s.ui_scale-0.8)/0.05),0,4),func(i): s.ui_scale=0.8+i*0.05; show_page())
			app.ui.slider(right,"Opacidade dos efeitos",s.effect_opacity,0,1,0.05,func(v): s.effect_opacity=v)
			app.ui.slider(right,"Velocidade do jogo",s.speed,0.5,1,0.05,func(v): s.speed=v)
			app.ui.button(right,"CONFORTO VISUAL",func(): s.reduced_flash=true; s.shake=0; s.post_fx=0; s.particles=0.2; s.contrast=true; show_page())
			app.ui.label(right,"Assistências mantêm a progressão da campanha.\nRecordes assistidos são identificados.\nIdioma do conteúdo: Português (Brasil).",15)
		5:
			app.ui.select(left,"Perfil de entrada",["Padrão","Somente teclado","Teclado + mouse","Controle","Personalizado"],s.input_preset,func(i): s.input_preset=i; s.aim_mode=i if i<4 else s.aim_mode)
			app.ui.label(left,app.input.keyboard_hint(),15)
			for pair in [["move_x_axis","Eixo horizontal · movimento"],["move_y_axis","Eixo vertical · movimento"],["aim_x_axis","Eixo horizontal · mira"],["aim_y_axis","Eixo vertical · mira"]]: app.ui.select(left,pair[1],["0 · Left X","1 · Left Y","2 · Right X","3 · Right Y","4 · Gatilho esquerdo","5 · Gatilho direito"],int(s[pair[0]]),func(i): s[pair[0]]=i)
			for pair in [["invert_x","Inverter mira horizontal"],["invert_y","Inverter mira vertical"]]: toggle(right,pair)
			for pair in [["move_deadzone","Zona morta · movimento",0.05,0.5],["aim_deadzone","Zona morta · mira",0.05,0.5],["aim_response","Resposta da mira",0.25,2.0],["vibration","Vibração",0.0,1.0]]: app.ui.slider(right,pair[1],s[pair[0]],pair[2],pair[3],0.05,func(v): s[pair[0]]=v)
			app.ui.select(right,"Espera para repetir navegação",["0,2 s","0,35 s","0,5 s","0,8 s"],maxi(0,[0.2,0.35,0.5,0.8].find(s.menu_delay)),func(i): s.menu_delay=[0.2,0.35,0.5,0.8][i])
			app.ui.select(right,"Intervalo da navegação",["Rápido · 0,07 s","Normal · 0,12 s","Lento · 0,25 s"],maxi(0,[0.07,0.12,0.25].find(s.menu_interval)),func(i): s.menu_interval=[0.07,0.12,0.25][i])
			app.ui.button(right,"TESTAR VIBRAÇÃO",func(): app.input.rumble(0.7,0.3,s.vibration))
		6:
			app.ui.select(left,"Idioma do conteúdo",["Português (Brasil)"],0,func(_i): s.language=0; TranslationServer.set_locale("pt_BR"))
			toggle(left,["subtitles","Legendas narrativas"])
			app.ui.label(right,"Texto, menus, história e tutorial em português brasileiro.

Os nomes próprios dos Arquitetos e ataques preservam a identidade da Grid.

Esta edição inclui um idioma.",17)
	var bottom=app.ui.row(app.ui.box(Vector2(60,620),1160))
	app.ui.primary(bottom,"APLICAR",app.apply_settings)
	app.ui.button(bottom,"RESTAURAR PADRÕES",func():
		var bindings=s.bindings
		app.state.settings=app.State.defaults()
		app.state.settings.bindings=bindings
		app.audio.apply()
		show_page())
	app.ui.button(bottom,"CANCELAR / VOLTAR",app.cancel_settings)

func toggle(parent: Node,pair: Array,audio: bool=false) -> void:
	app.ui.check(parent,pair[1],app.state.settings[pair[0]],func(v):
		app.state.settings[pair[0]]=v
		if audio: app.audio.apply())
