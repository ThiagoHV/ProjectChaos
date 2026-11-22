extends RefCounted
## One input sample per physics tick, independent of rendered-frame Input edges.
var current: Dictionary={}
var previous: Dictionary={}

func advance(sample: Dictionary) -> void:
	previous=current
	current=sample.duplicate()

func down(action: String) -> bool:
	return bool(current.get(action,false))

func pressed(action: String) -> bool:
	return down(action) and not bool(previous.get(action,false))

func movement(_deadzone: float=0.2,_settings: Dictionary={}) -> Vector2:
	return Vector2(float(current.get("x",0)),float(current.get("y",0))).limit_length()

func profile_mode(_settings: Dictionary) -> int:
	return 1

func aim_direction() -> Vector2:
	return Vector2(float(current.get("aim_x",0)),float(current.get("aim_y",0))).limit_length()

func rumble(_strength: float,_duration: float,_level: float) -> void:
	pass

func label(action: String,_device: String="") -> String:
	return action
