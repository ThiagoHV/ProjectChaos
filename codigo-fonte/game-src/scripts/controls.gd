extends RefCounted
const ACTIONS = {"left":"Esquerda","right":"Direita","up":"Cima","down":"Baixo","jump":"Pular","dash":"Dash","fire":"Ataque principal","special":"Especial","parry":"Parry","rupture":"Ruptura","pause":"Pausar","restart":"Reiniciar","interact":"Interagir / confirmar","info":"Informações","aim_left":"Mirar à esquerda","aim_right":"Mirar à direita","aim_up":"Mirar acima","aim_down":"Mirar abaixo"}
const KEYS = {"left":KEY_A,"right":KEY_D,"up":KEY_W,"down":KEY_S,"jump":KEY_SPACE,"dash":KEY_SHIFT,"parry":KEY_E,"rupture":KEY_Q,"pause":KEY_ESCAPE,"restart":KEY_R,"interact":KEY_F,"info":KEY_TAB,"aim_left":KEY_LEFT,"aim_right":KEY_RIGHT,"aim_up":KEY_UP,"aim_down":KEY_DOWN}
const PADS = {"jump":JOY_BUTTON_A,"dash":JOY_BUTTON_B,"parry":JOY_BUTTON_X,"rupture":JOY_BUTTON_Y,"pause":JOY_BUTTON_START,"info":JOY_BUTTON_BACK}
var bindings: Dictionary = {}

func setup(saved: Dictionary = {}) -> void:
	bindings.clear()
	for action in ACTIONS:
		var events: Array = []
		if KEYS.has(action): events.append({"type":"key","code":KEYS[action]})
		if action == "fire": events.append({"type":"mouse","code":MOUSE_BUTTON_LEFT})
		if action == "special": events.append({"type":"mouse","code":MOUSE_BUTTON_RIGHT})
		if action == "fire": events.append({"type":"key","code":KEY_J})
		if action in ["fire","special"]: events.append({"type":"pad_axis","code":JOY_AXIS_TRIGGER_RIGHT if action=="fire" else JOY_AXIS_TRIGGER_LEFT,"sign":1.0})
		if PADS.has(action): events.append({"type":"pad","code":PADS[action]})
		var candidate=saved.get(action,events)
		var valid=candidate is Array and candidate.size()<=4
		if valid:
			for b in candidate:
				if not b is Dictionary or not b.get("type","") in ["key","mouse","pad","pad_axis"] or (not b.get("code") is float and not b.get("code") is int): valid=false; break
		bindings[action] = (candidate if valid else events).duplicate(true)
		apply(action)
	for pair in [["ui_up",KEY_W],["ui_down",KEY_S],["ui_left",KEY_A],["ui_right",KEY_D]]:
		var e = InputEventKey.new()
		e.physical_keycode = pair[1]
		if not InputMap.action_has_event(pair[0],e): InputMap.action_add_event(pair[0],e)

func apply(action: String) -> void:
	var name = "chaos_" + action
	if not InputMap.has_action(name): InputMap.add_action(name,0.2)
	InputMap.action_erase_events(name)
	for b in bindings[action]:
		InputMap.action_add_event(name, event_from(b))

func event_from(b: Dictionary) -> InputEvent:
	var e: InputEvent
	match b.type:
		"key":
			e = InputEventKey.new()
			e.physical_keycode = int(b.code)
		"mouse":
			e = InputEventMouseButton.new()
			e.button_index = int(b.code)
		"pad_axis":
			e=InputEventJoypadMotion.new()
			e.axis=int(b.code)
			e.axis_value=float(b.get("sign",1))
		_:
			e = InputEventJoypadButton.new()
			e.button_index = int(b.code)
	return e

func encode(e: InputEvent) -> Dictionary:
	if e is InputEventKey and e.pressed and not e.echo and not e.alt_pressed and not e.ctrl_pressed and not e.meta_pressed:
		return {"type":"key","code":e.physical_keycode}
	if e is InputEventMouseButton and e.pressed and e.button_index <= 3:
		return {"type":"mouse","code":e.button_index}
	if e is InputEventJoypadButton and e.pressed:
		return {"type":"pad","code":e.button_index}
	if e is InputEventJoypadMotion and absf(e.axis_value)>0.75:
		return {"type":"pad_axis","code":e.axis,"sign":signf(e.axis_value)}
	return {}

func conflict(b: Dictionary, except: String) -> String:
	for a in bindings:
		if a != except and b in bindings[a]: return a
	return ""

func bind(action: String, b: Dictionary, secondary: bool = false) -> void:
	var category = "pad" if b.type.begins_with("pad") else "desktop"
	var retained: Array = []
	var desktop: Array = []
	for old in bindings[action]:
		if (old.type.begins_with("pad")) != (category == "pad"): retained.append(old)
		elif not old.type.begins_with("pad"): desktop.append(old)
	if secondary and not desktop.is_empty(): retained.append(desktop[0])
	retained.append(b)
	bindings[action] = retained
	setup(bindings.duplicate(true))

func label(action: String, device_filter: String="", device_name: String="") -> String:
	var names=PackedStringArray()
	if device_name.is_empty() and not Input.get_connected_joypads().is_empty(): device_name=Input.get_joy_name(Input.get_connected_joypads()[0])
	for binding in bindings.get(action,[]):
		var pad=binding.type.begins_with("pad")
		if device_filter=="pad" and not pad: continue
		if device_filter=="desktop" and pad: continue
		names.append(binding_label(binding,device_name))
	return " / ".join(names) if not names.is_empty() else "Sem atalho"

static func binding_label(binding: Dictionary,device_name: String="") -> String:
	var device=device_name.to_lower()
	var sony="sony" in device or "dualsense" in device or "dualshock" in device or "playstation" in device
	var xbox=device.is_empty() or "xbox" in device or "xinput" in device
	if binding.type=="key": return OS.get_keycode_string(int(binding.code))
	if binding.type=="mouse": return {1:"Mouse esquerdo",2:"Mouse direito",3:"Mouse central"}.get(int(binding.code),"Mouse "+str(binding.code))
	if binding.type=="pad_axis":
		if binding.get("sign",1)>0 and (sony or xbox):
			if int(binding.code)==JOY_AXIS_TRIGGER_LEFT: return "L2" if sony else "LT"
			if int(binding.code)==JOY_AXIS_TRIGGER_RIGHT: return "R2" if sony else "RT"
		return "Eixo %d%s" % [binding.code,"+" if binding.get("sign",1)>0 else "−"]
	if not sony and not xbox: return "Botão "+str(int(binding.code)+1)
	var labels={0:"×" if sony else "A",1:"○" if sony else "B",2:"□" if sony else "X",3:"△" if sony else "Y",4:"Share" if sony else "View",6:"Options" if sony else "Start",9:"L1" if sony else "LB",10:"R1" if sony else "RB"}
	return labels.get(int(binding.code),"Botão "+str(int(binding.code)+1))

func resolve_binding(action: String,binding: Dictionary,secondary: bool,swap: bool) -> void:
	var previous: Dictionary={}
	for old in bindings[action]:
		if old.type.begins_with("pad")==binding.type.begins_with("pad"):
			previous=old
			break
	var displaced=conflict(binding,action)
	# Remove every duplicate, including bindings inherited from older saves.
	for other in bindings:
		if other!=action: bindings[other].erase(binding)
	if swap and not displaced.is_empty() and not previous.is_empty() and previous!=binding:
		bindings[action].erase(previous)
		bindings[displaced].append(previous)
	bind(action,binding,secondary)

func keyboard_hint() -> String:
	return "Mover: %s / %s / %s / %s\nMira por teclas: %s / %s / %s / %s\nDisparar: %s\nAltere os atalhos na tela Controles." % [label("up","desktop"),label("left","desktop"),label("down","desktop"),label("right","desktop"),label("aim_up","desktop"),label("aim_left","desktop"),label("aim_down","desktop"),label("aim_right","desktop"),label("fire","desktop")]

func help_text(device_filter: String,settings: Dictionary={}) -> String:
	var lines=PackedStringArray()
	if device_filter=="pad":
		var axes=["esquerdo X","esquerdo Y","direito X","direito Y","gatilho esquerdo","gatilho direito"]
		lines.append("Mover: %s / %s\nMirar: %s / %s" % [axes[int(settings.get("move_x_axis",0))],axes[int(settings.get("move_y_axis",1))],axes[int(settings.get("aim_x_axis",2))],axes[int(settings.get("aim_y_axis",3))]])
	else: lines.append("Mover: %s · %s · %s · %s" % [label("up","desktop"),label("left","desktop"),label("down","desktop"),label("right","desktop")])
	for action in ["fire","special","jump","dash","parry","rupture","pause"]:
		lines.append(ACTIONS[action]+": "+label(action,device_filter))
	return "\n".join(lines)

func down(a: String) -> bool:
	return Input.is_action_pressed("chaos_"+a)
func pressed(a: String) -> bool:
	return Input.is_action_just_pressed("chaos_"+a)
func aim_direction() -> Vector2:
	return Input.get_vector("chaos_aim_left","chaos_aim_right","chaos_aim_up","chaos_aim_down")
func movement(deadzone: float = 0.2,settings: Dictionary={}) -> Vector2:
	var move=Input.get_vector("chaos_left","chaos_right","chaos_up","chaos_down",deadzone)
	if not Input.get_connected_joypads().is_empty() and profile_mode(settings) not in [1,2]:
		var device=Input.get_connected_joypads()[0]
		var stick=Vector2(Input.get_joy_axis(device,int(settings.get("move_x_axis",0))),Input.get_joy_axis(device,int(settings.get("move_y_axis",1))))
		if stick.length()>deadzone: move+=stick.normalized()*clampf((stick.length()-deadzone)/(1-deadzone),0,1)
	return move.limit_length(1)

func rumble(strength: float,duration: float,level: float) -> void:
	if level<=0: return
	for id in Input.get_connected_joypads(): Input.start_joy_vibration(id,strength*level,strength*level,duration)

static func profile_mode(settings: Dictionary) -> int:
	return int(settings.get("aim_mode",0)) if int(settings.get("input_preset",0))==4 else int(settings.get("input_preset",0))
