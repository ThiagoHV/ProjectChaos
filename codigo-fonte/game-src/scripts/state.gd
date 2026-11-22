extends RefCounted
const Data = preload("res://scripts/data.gd")
var root_path = "user://"
var settings: Dictionary = defaults()
var slots: Array = [{}, {}, {}]
var active_slot = 0
var difficulty = 1
var save_error = ""
var recovered = false
var last_saved_msec=-10000

static func defaults() -> Dictionary:
	var base={"master":0.8,"music":0.55,"sfx":0.7,"ui":0.6,"quality":2,"shake":0.3,"reduced_flash":true,"contrast":false,"assist":false,"speed":1.0,"fullscreen":false,"vsync":true,"fps":60,"bindings":{},"mute_unfocused":true,"move_deadzone":0.2,"aim_deadzone":0.22,"aim_response":1.0,"vibration":0.5,"crosshair":1.0,"color_profile":0}
	base.merge(preload("res://scripts/preferences.gd").defaults())
	if OS.has_feature("web"):
		preload("res://scripts/preferences.gd").preset(base,0)
	return base

static func fresh() -> Dictionary:
	return {"unlocked":0,"cores":[],"fragments":0,"weapons":[0],"weapon":0,"special":0,"passives":[],"upgrades":[],"records":{},"achievements":[],"achievement_ids":[],"secret_wins":[],"endings":[],"perfect_bosses":[],"hard_bosses":[],"master_bosses":[],"history":[],"best_ranks":{},"best_damage":{},"best_combo":{},"best_attempts":{},"chapter_failures":{},"stats":{"attempts":0,"wins":0,"losses":0,"time":0.0,"shots":0,"hits":0,"damage":0.0,"parries":0,"dodges":0,"ruptures":0,"dashes":0,"distance":0.0,"dealt":0.0},"difficulty":1,"date":"","infinite":0,"skin":0,"tutorial_complete":false,"seen_intros":[],"seen_chapters":[],"session_time":0.0,"abandoned":0,"ending_choice":"","rush_best":0.0,"run_records":{},"boss_stats":{}}

func profile() -> Dictionary:
	if slots[active_slot].is_empty():
		slots[active_slot] = fresh()
	return slots[active_slot]

func load_all() -> void:
	var loaded = read_json("settings")
	settings=preload("res://scripts/settings_manager.gd").clean(loaded,defaults())
	if loaded is Dictionary and not loaded.has("display_mode") and settings.fullscreen: settings.display_mode=1
	var saved = read_json("campaigns")
	if saved is Dictionary and saved.get("slots") is Array and saved.slots.size() == 3:
		for i in 3:
			slots[i]={}
			if saved.slots[i] is Dictionary and not saved.slots[i].is_empty():
				var clean = fresh()
				for k in clean:
					if saved.slots[i].has(k):
						var value=saved.slots[i][k]
						if typeof(value)==typeof(clean[k]): clean[k]=value
						elif (value is float or value is int) and (clean[k] is float or clean[k] is int): clean[k]=float(value) if clean[k] is float else int(value)
				clean.unlocked = clampi(int(clean.unlocked), 0, 11)
				clean.weapon = clampi(int(clean.weapon),0,11)
				for key in fresh().stats:
					if not clean.stats.has(key): clean.stats[key]=fresh().stats[key]
				clean.special=clampi(int(clean.special),0,7)
				clean.skin=clampi(int(clean.skin),0,8)
				for key in ["achievement_ids","secret_wins","endings","perfect_bosses","hard_bosses","master_bosses","history","seen_intros","seen_chapters"]:
					if not clean[key] is Array: clean[key]=[]
				for key in ["best_ranks","best_damage","best_combo","best_attempts","chapter_failures"]:
					if not clean[key] is Dictionary: clean[key]={}
				preload("res://scripts/save_validation.gd").clean(clean)
				for key in clean.records:
					if clean.records[key] is Dictionary:
						var score=["D","C","B","A","S","S+"].find(str(clean.records[key].get("rank","D")))
						clean.best_ranks[key]=maxi(int(clean.best_ranks.get(key,0)),score)
						if not clean.best_damage.has(key) and clean.records[key].has("damage"): clean.best_damage[key]=clean.records[key].damage
				# JSON lê números como float; coleções de IDs precisam de inteiros.
				for key in ["cores","weapons","passives","achievement_ids","secret_wins","perfect_bosses","hard_bosses","master_bosses","seen_intros","seen_chapters"]:
					var normalized=[]
					var limit={"cores":11,"weapons":11,"passives":15,"achievement_ids":59}.get(key,14)
					for value in clean[key]:
						if (value is int or value is float) and value>=0 and value<=limit and int(value) not in normalized: normalized.append(int(value))
					clean[key]=normalized
				clean.passives=clean.passives.slice(0,2)
				if 0 not in clean.weapons: clean.weapons.push_front(0)
				if clean.weapon not in clean.weapons: clean.weapon=0
				var valid_upgrades=[]
				for upgrade in clean.upgrades:
					if upgrade is String and Data.UPGRADES.any(func(u): return u[0]==upgrade) and upgrade not in valid_upgrades: valid_upgrades.append(upgrade)
				clean.upgrades=valid_upgrades
				for key in fresh().stats:
					var value=clean.stats[key]
					clean.stats[key]=maxf(0,float(value)) if (value is float or value is int) and is_finite(float(value)) else 0
				clean.fragments=maxi(0,clean.fragments)
				clean.difficulty=clampi(clean.difficulty,0,5)
				clean_run_records(clean)
				slots[i] = clean
		active_slot = clampi(int(saved.get("active",0)),0,2)
	difficulty = clampi(int(profile().difficulty),0,5) if not slots[active_slot].is_empty() else 1

static func nonnegative(value: Variant) -> float:
	return maxf(0,float(value)) if (value is int or value is float) and is_finite(float(value)) else 0.0

static func clean_run_records(profile: Dictionary) -> void:
	var counts={}
	for key in profile.boss_stats:
		if not str(key).is_valid_int() or int(key)<0 or int(key)>14 or not profile.boss_stats[key] is Dictionary: continue
		var source=profile.boss_stats[key]
		var wins=int(nonnegative(source.get("wins",0)))
		var losses=int(nonnegative(source.get("losses",0)))
		counts[str(int(key))]={"attempts":maxi(wins+losses,int(nonnegative(source.get("attempts",0)))),"wins":wins,"losses":losses}
	profile.boss_stats=counts
	var records={}
	for key in profile.run_records:
		var record=profile.run_records[key]
		if not record is Dictionary or record.get("kind") not in ["rush","infinite"]: continue
		if not record.get("order") is Array or not record.get("difficulties") is Array or not record.get("assisted") is bool: continue
		var order=[]
		var levels=[]
		var valid=record.order.size()<=20 and not record.difficulties.is_empty()
		for boss in record.order:
			if (not boss is int and not boss is float) or not is_finite(float(boss)) or boss!=int(boss) or boss<0 or boss>14: valid=false
			else: order.append(int(boss))
		for level in record.difficulties:
			if (not level is int and not level is float) or not is_finite(float(level)) or level!=int(level) or level<0 or level>5: valid=false
			elif int(level) not in levels: levels.append(int(level))
		if record.kind=="rush" and order.is_empty(): valid=false
		if record.kind=="infinite" and not order.is_empty(): valid=false
		var value=nonnegative(record.get("value",0))
		if not valid or value<=0: continue
		var target={"run_records":records}
		preload("res://scripts/run_rules.gd").record(target,record.kind,order,levels,record.assisted,value,int(nonnegative(record.get("score",0))))
	profile.run_records=records

func read_json(name: String) -> Variant:
	if OS.has_feature("web") and root_path == "user://":
		var cloud = JavaScriptBridge.get_interface("ChaosCloud")
		return JSON.parse_string(str(cloud.read(name)))
	for suffix in [".json", ".bak"]:
		var path = root_path + name + suffix
		if FileAccess.file_exists(path):
			var parser = JSON.new()
			var valid = parser.parse(FileAccess.get_file_as_string(path)) == OK
			var data = parser.data
			if name=="campaigns" and valid: valid=valid_campaigns(data)
			if valid and data is Dictionary:
				if suffix == ".bak": recovered = true
				return data
	return null

func valid_campaigns(data: Variant) -> bool:
	if not data is Dictionary or not data.get("slots") is Array or data.slots.size()!=3: return false
	for p in data.slots:
		if not p is Dictionary: return false
		if p.is_empty(): continue
		for k in ["cores","weapons","passives","upgrades","achievements"]:
			if not p.get(k) is Array: return false
		if not p.get("stats") is Dictionary or not p.get("records") is Dictionary: return false
		for k in ["attempts","wins","losses","time","shots","hits","damage","parries","dodges","ruptures","dashes"]:
			if not p.stats.get(k) is float and not p.stats.get(k) is int: return false
		for k in ["unlocked","weapon","special","fragments","difficulty","infinite"]:
			if not p.get(k) is float and not p.get(k) is int: return false
		for c in p.cores:
			if (not c is float and not c is int) or c<0 or c>11: return false
	return true

func write_json(name: String, data: Dictionary) -> bool:
	if OS.has_feature("web") and root_path == "user://":
		var cloud = JavaScriptBridge.get_interface("ChaosCloud")
		var accepted = bool(cloud.write(name, JSON.stringify(data)))
		save_error = "" if accepted else "Não foi possível salvar na conta. Confira o aviso abaixo do jogo."
		if accepted: last_saved_msec = Time.get_ticks_msec()
		return accepted
	var path = root_path + name
	var f = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		save_error = "Não foi possível gravar. Verifique o acesso à pasta de saves."
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.flush()
	var write_error=f.get_error()
	f.close()
	if write_error!=OK:
		save_error="Não foi possível concluir a gravação. Verifique o espaço disponível."
		return false
	if FileAccess.file_exists(path + ".json"):
		var parser = JSON.new()
		if parser.parse(FileAccess.get_file_as_string(path + ".json")) == OK and parser.data is Dictionary:
			DirAccess.copy_absolute(path + ".json", path + ".bak")
	var err = DirAccess.rename_absolute(path + ".tmp", path + ".json")
	if err != OK:
		save_error = "Falha ao concluir o salvamento (%s)." % err
		return false
	save_error = ""
	last_saved_msec=Time.get_ticks_msec()
	return true

func save_settings() -> void:
	preload("res://scripts/settings_manager.gd").save(self)

func save_campaign() -> void:
	if not slots[active_slot].is_empty():
		profile().date = Time.get_datetime_string_from_system().replace("T", " ")
		profile().difficulty = difficulty
	write_json("campaigns", {"version":3,"slots":slots,"active":active_slot})

func unlock_achievement(id: String) -> void:
	if not id in profile().achievements:
		profile().achievements.append(id)

func apply_video() -> void:
	Engine.max_fps = int(settings.fps)
	if DisplayServer.get_name() == "headless": return
	# The HTML shell owns browser sizing and fullscreen (user gesture required).
	if OS.has_feature("web"):
		var web_tree=Engine.get_main_loop()
		if web_tree is SceneTree: web_tree.root.msaa_2d=Viewport.MSAA_DISABLED
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED)
	var modes=[DisplayServer.WINDOW_MODE_WINDOWED,DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	DisplayServer.window_set_mode(modes[int(settings.display_mode)])
	settings.fullscreen=int(settings.display_mode)>0
	var sizes=preload("res://scripts/preferences.gd").resolutions()
	settings.resolution=clampi(int(settings.resolution),0,sizes.size()-1)
	if settings.display_mode==0:
		DisplayServer.window_set_size(sizes[settings.resolution])
		DisplayServer.window_set_position(DisplayServer.screen_get_position()+(DisplayServer.screen_get_size()-sizes[settings.resolution])/2)
	var tree=Engine.get_main_loop()
	if tree is SceneTree: tree.root.msaa_2d=Viewport.MSAA_DISABLED

