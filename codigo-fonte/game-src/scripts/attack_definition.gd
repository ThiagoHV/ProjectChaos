extends Resource
## Um ataque possui identidade, agenda e parâmetros editáveis, sem duplicar emissores.
@export var identifier: String
@export var display_name: String
@export var patterns: Array[int] = []
@export var warning: float = 0.9
@export var duration: float = 3.2
@export var recovery: float = 0.9
@export var phase: int = 1
@export var speed: float = 180.0
@export var damage: float = 12.0
@export var density: float = 1.0
@export var shape: String = "circle"
@export var lifetime: float = 8.0

@export_category("Emissores · valores vazios preservam a receita")
@export var emitter_defaults: Dictionary={}
@export var pattern_overrides: Dictionary={}
@export var schema_version: int=2
@export var hazard_defaults: Dictionary={}
@export var hazard_overrides: Dictionary={}
@export var geometry: Dictionary={}
@export var force_defaults: Dictionary={}

func bounded(values: Dictionary, limits: Dictionary) -> Dictionary:
	var clean={}
	for key in limits:
		var value=values.get(key)
		if (value is float or value is int) and is_finite(float(value)):
			clean[key]=clampf(float(value),limits[key][0],limits[key][1])
	return clean

func hazard(kind: String) -> Dictionary:
	var values=hazard_defaults.duplicate(true)
	if hazard_overrides.get(kind) is Dictionary: values.merge(hazard_overrides[kind],true)
	var clean=bounded(values,{"radius":[2,250],"width":[2,80],"warning":[0.35,5],"lifetime":[0.1,12],"damage":[0,200],"speed_scale":[0.1,3],"rotation":[-1.5,1.5],"growth":[0,100],"size_scale":[0.25,2]})
	if values.get("harmful") is bool: clean.harmful=values.harmful
	if values.get("color") is Color and is_finite(values.color.r) and is_finite(values.color.g) and is_finite(values.color.b): clean.color=Color(values.color,1)
	if values.get("offset") is Vector2 and values.offset.is_finite(): clean.offset=values.offset.clamp(Vector2(-400,-200),Vector2(400,200))
	return clean

func geometry_values() -> Dictionary:
	return bounded(geometry,{"spacing":[35,250],"safe_width":[65,220],"rows":[1,9],"columns":[3,16],"samples_per_side":[3,12],"orbit_radius":[30,250],"orbit_speed":[-2,2],"release_at":[0.5,5],"reflection_limit":[0,6],"seek_duration":[0,2],"seek_turn":[0.1,3],"branch_depth":[0,3]})

func force_values() -> Dictionary:
	return bounded(force_defaults,{"strength_scale":[-2,2],"rotation":[-2,2],"warning":[0.5,5],"lifetime":[0.2,6]})

## Schema is applied on loading, and shared by bullet, fan, radial and laser emitters.
## Per-pattern overrides use the string form of the pattern ID (1–80).
func emission(pattern: int=0) -> Dictionary:
	var values=emitter_defaults.duplicate(true)
	var override=pattern_overrides.get(str(pattern),{})
	if override is Dictionary: values.merge(override,true)
	var clean={}
	var limits={"count":[1,96],"acceleration":[-400,400],"angle":[-TAU,TAU],"spread":[0,PI],"interval":[0.05,10],"radius":[2,40],"warning":[0,5],"speed_scale":[0.1,3],"lifetime":[0.1,20],"damage":[0,200],"depth":[0,3],"turn":[-3,3],"branch_turn":[-3,3],"frequency":[0.1,12]}
	for key in limits:
		var value=values.get(key)
		if (value is float or value is int) and is_finite(float(value)):
			clean[key]=clampf(float(value),limits[key][0],limits[key][1])
	if values.get("offset") is Vector2 and values.offset.is_finite(): clean.offset=values.offset.clamp(Vector2(-1160,-480),Vector2(1160,480))
	if values.get("color") is Color and is_finite(values.color.r) and is_finite(values.color.g) and is_finite(values.color.b): clean.color=Color(values.color,1)
	if values.get("origin","") in ["recipe","boss","recorded","arena"]: clean.origin=values.origin
	if values.get("behavior","") in ["circle","triangle","square","seek","curve","sine","tri_wave","accelerated","trail","explosive","recursive","zigzag","split","frozen","bounce"]: clean.behavior=values.behavior
	for key in ["parry","harmful","mirror"]:
		if values.get(key) is bool: clean[key]=values[key]
	if values.get("min_difficulty") is int: clean.min_difficulty=clampi(values.min_difficulty,0,5)
	if values.get("max_difficulty") is int: clean.max_difficulty=clampi(values.max_difficulty,0,5)
	return clean
