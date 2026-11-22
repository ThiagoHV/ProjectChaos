extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var state=preload("res://scripts/state.gd").new()
	state.difficulty=2
	state.settings.assist=true
	var input=preload("res://scripts/controls.gd").new()
	input.setup()
	var audio=preload("res://scripts/audio.gd").new()
	audio.state=state
	root.add_child(audio)
	var battle=preload("res://scripts/battle.gd").new()
	battle.state=state
	battle.input=input
	battle.audio=audio
	root.add_child(battle)
	battle.set_physics_process(false)
	battle.start(0,{"training":true})
	battle.intro=0
	battle.stage="recover"
	Input.action_press("chaos_fire")
	for frame in 15000:
		battle.step(1.0/60)
		if battle.ended: break
	print("PROBE ",{"hp":battle.boss_hp,"phase":battle.phase,"forms":battle.mechanics.forms,"ratio":battle.boss_hp/battle.boss_max,"stage":battle.stage,"aim":battle.player.aim})
	Input.action_release("chaos_fire")
	quit()
