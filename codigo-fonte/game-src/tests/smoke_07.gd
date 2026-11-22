extends RefCounted
func run(app) -> void:
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	app.state.settings=app.State.defaults()
	app.show_main()
	for frame in 90: await app.get_tree().process_frame
	app.mode="training"
	app.state.settings.assist=true
	app.begin(3,{"training":true,"phase":2,"lock_phase":true,"pattern":"b03_a05"})
	app.battle.intro=0
	app.battle.stage="recover"
	Input.action_press("chaos_fire")
	for frame in 300: await app.get_tree().physics_frame
	Input.action_release("chaos_fire")
	await RenderingServer.frame_post_draw
	app.get_viewport().get_texture().get_image().save_png("user://tests/export-combat-0.10.png")
	app.show_pause()
	for frame in 30: await app.get_tree().process_frame
	app.resume()
	for frame in 30: await app.get_tree().process_frame
	app.show_main()
	print("SMOKE_OK native rendering, combat, pause, resume, menu; normal quit flow")
	await app.quit_game()
