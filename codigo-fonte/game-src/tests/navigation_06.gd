extends RefCounted
func run(app,suite) -> void:
	print("TEST: navigation 0.6")
	app.show_bosses()
	suite.check(app.ui.first!=null,"Seleção de bosses funciona sem batalha ativa")
	app.show_boss_detail(0)
	await app.get_tree().process_frame
	var detail_labels=app.host.find_children("*","Label",true,false)
	suite.check(detail_labels.any(func(l): return "Tentativas:" in l.text),"Página do boss exibe estatísticas por confronto")
	suite.check(app.host.find_children("*","Button",true,false).any(func(b): return b.text=="EQUIPAMENTOS"),"Página do boss permite preparar equipamento")
	app.show_main()
	await app.get_tree().process_frame
	var buttons=app.host.find_children("*","Button",true,false)
	var controls=buttons.filter(func(b): return "03" in b.text)[0]
	controls.grab_focus()
	app.show_controls(app.show_main)
	await app.get_tree().process_frame
	var pause=app.host.find_children("*","Button",true,false).filter(func(b): return b.text.begins_with("Pausar"))[0]
	suite.check(not pause.disabled,"Tela permite remapear pausa")
	var labels=app.host.find_children("*","Label",true,false)
	suite.check(labels.any(func(l): return "Ataque principal: RT" in l.text),"Ajuda de controle mostra gatilho padrão")
	app.show_main()
	await app.get_tree().process_frame
	suite.check(app.get_viewport().gui_get_focus_owner().text.begins_with("03"),"Voltar restaura foco do submenu")
	var first=app.get_viewport().gui_get_focus_owner()
	app.ui.navigate("ui_down")
	suite.check(app.get_viewport().gui_get_focus_owner()!=first,"Navegação programável move foco visível")
	app.state.settings.input_preset=1
	app.input.bind("fire",{"type":"key","code":KEY_K})
	app.save_bindings()
	suite.check(app.state.settings.input_preset==4 and app.input.profile_mode(app.state.settings)==1,"Remapear mantém mira de teclado no perfil personalizado")
	app.input.setup()
	app.save_bindings(false)
	suite.check(app.state.settings.input_preset==0,"Restaurar controles recupera perfil padrão")
	app.show_main()
