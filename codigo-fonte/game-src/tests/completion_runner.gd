extends RefCounted
func run(app) -> void:
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	app.state.settings=app.State.defaults()
	var b=app.Battle.new()
	b.state=app.state
	b.input=app.input
	b.audio=app.audio
	app.add_child(b)
	b.set_physics_process(false)
	var suite=preload("res://tests/suite.gd").new()
	preload("res://tests/completion_06.gd").new().run(app,suite,b)
	await preload("res://tests/survival_06.gd").new().run(app,suite,b)
	await preload("res://tests/navigation_06.gd").new().run(app,suite)
	var report={"checks":suite.checks,"failures":suite.failures,"passed":suite.failures.is_empty()}
	var file=FileAccess.open(("res://documentation/" if OS.has_feature("editor") else "user://tests/")+"completion-results.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	file.close()
	print("COMPLETION_RESULTS ",report)
	b.queue_free()
	app.get_tree().quit(0 if suite.failures.is_empty() else 1)
