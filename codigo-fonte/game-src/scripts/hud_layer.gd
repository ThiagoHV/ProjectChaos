extends Node2D
var battle
var state
var renderer=preload("res://scripts/render.gd").new()
var health=-1.0
var boss_health=-1.0
func _process(dt: float) -> void:
	visible=is_instance_valid(battle) and not battle.paused and not battle.ended
	if is_instance_valid(battle) and battle.boss!=null:
		health=battle.player.hp if health<0 else lerpf(health,battle.player.hp,1-exp(-dt*14))
		boss_health=battle.boss_hp if boss_health<0 else lerpf(boss_health,battle.boss_hp,1-exp(-dt*14))
	queue_redraw()
func _draw() -> void:
	if is_instance_valid(battle) and battle.boss!=null: renderer.hud(battle,self)
