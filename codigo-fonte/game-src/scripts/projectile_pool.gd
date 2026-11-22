extends RefCounted
const Balance=preload("res://resources/combat_balance.tres")
## Dicionários reciclados; o pool não altera o teto de projéteis ativos.
var available: Array[Dictionary] = []
var created = 0
var reused = 0


func acquire(pos: Vector2, velocity: Vector2, kind: String, parry: bool, radius: float) -> Dictionary:
	var bullet: Dictionary
	if available.is_empty():
		bullet={}
		created+=1
	else:
		bullet=available.pop_back()
		reused+=1
	bullet.clear()
	bullet.merge({"p":pos,"origin":pos,"v":velocity,"kind":kind,"parry":parry,"r":radius,"age":0.0,"life":9.0,"bounces":0,"near":false,"awarded":false,"prev_dist":9999.0,"damage":12.0,"depth":0,"accel":0.0,"turn":0.35,"delay":0.0})
	return bullet

func release(bullet: Dictionary) -> void:
	if available.size()<Balance.projectile_limit: available.append(bullet)

func clear(active: Array) -> void:
	for bullet in active: release(bullet)
	active.clear()
