extends RefCounted
## Central schema: identifier, type, default, range/allowed values, category and application.
const GROUPS={
	"AudioSettings":["master","music","sfx","ui","ambient","dialogue","mute","stereo","sensitive_audio","bass","limiter","reduce_repeat","mute_unfocused"],
	"VideoSettings":["display_mode","resolution","render_scale","msaa","fullscreen","vsync","fps"],
	"GraphicsSettings":["quality","particles","trails","neon","background","post_fx","decorations","graphics_preset","shake","impact_fx","explosion_fx","effect_opacity","transition_intensity"],
	"AccessibilitySettings":["text_scale","ui_scale","subtitles","reduced_flash","contrast","assist","speed","crosshair","color_profile"],
	"InputSettings":["bindings","input_preset","aim_mode","menu_delay","menu_interval","invert_x","invert_y","move_x_axis","move_y_axis","aim_x_axis","aim_y_axis","dash_aim","toggle_fire","move_deadzone","aim_deadzone","aim_response","vibration"],
	"LanguageSettings":["language"]}
const RANGES={"speed":[0.5,1.0],"quality":[0,4],"graphics_preset":[0,5],"text_scale":[0.85,1.2],"ui_scale":[0.8,1.0],"render_scale":[0.5,1.0],"msaa":[0,3],"display_mode":[0,2],"resolution":[0,5],"input_preset":[0,4],"aim_mode":[0,3],"menu_delay":[0.15,0.8],"menu_interval":[0.05,0.4],"move_x_axis":[0,5],"move_y_axis":[0,5],"aim_x_axis":[0,5],"aim_y_axis":[0,5],"move_deadzone":[0.05,0.5],"aim_deadzone":[0.05,0.5],"aim_response":[0.25,2.0],"crosshair":[0.75,2.0],"color_profile":[0,2],"crosshair_color":[0,3]}
const ALLOWED={"fps":[0,30,60,75,120,144,165,240],"language":[0]}

static func schema(defaults: Dictionary) -> Dictionary:
	var result={}
	for id in defaults:
		var category="GameplaySettings"
		for group in GROUPS:
			if id in GROUPS[group]: category=group
		result[id]={"identifier":id,"type":typeof(defaults[id]),"default":defaults[id],"range":RANGES.get(id,[0,1] if defaults[id] is float else []),"allowed":ALLOWED.get(id,[]),"category":category,"apply":"apply","save":"save","restore":"restore"}
	return result

static func clean(values: Variant,defaults: Dictionary) -> Dictionary:
	var result=defaults.duplicate(true)
	if not values is Dictionary: return result
	var specs=schema(defaults)
	if not values.has("aim_mode"): result.aim_mode=clampi(int(values.get("input_preset",0)),0,3)
	for id in result:
		if not values.has(id): continue
		var value=values[id]
		var spec=specs[id]
		if spec.type in [TYPE_INT,TYPE_FLOAT]:
			if not (value is int or value is float) or not is_finite(float(value)): continue
			if not spec.allowed.is_empty() and value not in spec.allowed: continue
			if not spec.range.is_empty(): value=clampf(float(value),spec.range[0],spec.range[1])
			result[id]=int(value) if spec.type==TYPE_INT else float(value)
		elif typeof(value)==spec.type: result[id]=value.duplicate(true) if value is Dictionary else value
	return result

static func restore(values: Dictionary,defaults: Dictionary,category: String="") -> Dictionary:
	if category.is_empty(): return defaults.duplicate(true)
	var restored=values.duplicate(true)
	var specs=schema(defaults)
	for id in specs:
		if specs[id].category==category: restored[id]=defaults[id]
	return restored

static func apply(app,video: bool=true) -> void:
	app.state.settings=clean(app.state.settings,app.State.defaults())
	TranslationServer.set_locale("pt_BR")
	app.audio.apply()
	app.configure_world_view()
	if video: app.state.apply_video()

static func save(state) -> void:
	state.settings=clean(state.settings,state.defaults())
	state.write_json("settings",state.settings)
