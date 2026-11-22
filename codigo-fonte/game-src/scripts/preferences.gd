extends RefCounted

static func defaults() -> Dictionary:
	return {"ambient":0.45,"dialogue":0.8,"mute":false,"stereo":true,"sensitive_audio":false,"bass":0.5,"limiter":true,"reduce_repeat":false,"display_mode":0,"resolution":0,"render_scale":1.0,"msaa":0,"particles":0.7,"trails":0.7,"neon":0.7,"background":0.7,"post_fx":0.3,"decorations":0.7,"graphics_preset":2,"text_scale":1.0,"subtitles":true,"damage_numbers":true,"health_bars":true,"parry_info":true,"dodge_info":true,"show_combo":true,"show_crosshair":true,"simple_hud":false,"skip_intro":false,"skip_dialogue":false,"confirm_restart":true,"camera_motion":0.0,"input_preset":0,"aim_mode":0,"menu_delay":0.35,"menu_interval":0.12,"invert_x":false,"invert_y":false,"move_x_axis":0,"move_y_axis":1,"aim_x_axis":2,"aim_y_axis":3,"dash_aim":false,"toggle_fire":false,"language":0,"camera_zoom":true,"offscreen_warnings":true,"contextual_hints":true,"loading_tips":true,"crosshair_color":0,"ui_scale":1.0,"effect_opacity":0.7,"impact_fx":0.7,"explosion_fx":0.7,"transition_intensity":0.6}

static func resolutions() -> Array:
	var desktop=Vector2i(1920,1080) if DisplayServer.get_name()=="headless" else DisplayServer.screen_get_size()
	var sizes=[]
	for size in [Vector2i(1280,720),Vector2i(1366,768),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(3840,2160)]:
		if size.x<=desktop.x and size.y<=desktop.y: sizes.append(size)
	if sizes.is_empty(): sizes.append(desktop)
	return sizes

static func preset(settings: Dictionary,index: int) -> void:
	settings.graphics_preset=index
	if index==5: return
	settings.quality=index
	var level=[0.1,0.3,0.6,0.85,1.0][index]
	for key in ["particles","trails","neon","background","decorations","effect_opacity","impact_fx","explosion_fx"]: settings[key]=level
	settings.post_fx=0.0 if index<2 else level*0.6
	settings.msaa=0 if index<3 else index-2
