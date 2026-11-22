extends Node
## Síntese original: PCM pré-calculado; geração em memória apenas como fallback.
var state
var voices: Array = []
var cache: Dictionary = {}
var beat = 0.0
var combat_beat=0.0
var last_combat_step=-1
var step = 0
var battle = false
var phase = 1
var boss = 0
var muted = false
var narrative=""
var equalizer=AudioEffectEQ6.new()
var stereo_effect=AudioEffectStereoEnhance.new()
var limiter_effect=AudioEffectLimiter.new()
var recent: Dictionary={}
const MOTIFS=[[0,7,12,7,3,10,15,10],[0,4,7,12,7,4,2,9],[0,1,7,8,3,10,6,13],[0,4,11,7,14,9,5,12],[0,7,2,9,4,11,5,12],[0,2,7,5,10,7,3,12],[0,1,6,7,3,8,2,11],[0,3,7,10,7,3,0,12],[0,1,5,6,1,8,5,13],[0,4,7,11,0,3,7,10],[0,6,3,9,2,8,5,11],[0,7,10,14,3,12,7,15],[0,1,8,13,6,15,10,17],[0,7,3,10,2,9,5,12],[0,2,6,9,11,6,2,14]]

func _ready() -> void:
	for i in 24:
		var v = AudioStreamPlayer.new()
		# Stream mixing preserves volume buses, EQ and the comfort limiter on Web.
		if OS.has_feature("web"): v.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
		add_child(v)
		voices.append(v)
	for name in ["Music","SFX","UI","Ambient","Dialogue"]:
		if AudioServer.get_bus_index(name) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,name)
	AudioServer.add_bus_effect(0,equalizer)
	AudioServer.add_bus_effect(0,stereo_effect)
	AudioServer.add_bus_effect(0,limiter_effect)
	apply()

func apply() -> void:
	if state == null: return
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.0001,state.settings.master*(0.55 if state.settings.sensitive_audio else 1.0))))
	AudioServer.set_bus_mute(0,state.settings.mute or muted)
	equalizer.set_band_gain_db(0,(state.settings.bass-0.5)*12)
	equalizer.set_band_gain_db(1,(state.settings.bass-0.5)*6)
	stereo_effect.pan_pullout=1.0 if state.settings.stereo else 0.0
	stereo_effect.time_pullout_ms=4.0 if state.settings.stereo else 0.0
	limiter_effect.ceiling_db=-8.0 if state.settings.sensitive_audio else -1.0
	AudioServer.set_bus_effect_enabled(0,2,state.settings.limiter or state.settings.sensitive_audio)
	for pair in [["Music","music"],["SFX","sfx"],["UI","ui"],["Ambient","ambient"],["Dialogue","dialogue"]]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(pair[0]),linear_to_db(maxf(0.0001,state.settings[pair[1]])))

func tone(freq: float, duration: float, kind: int = 0, bus: String = "SFX", gain: float = 0.16, priority: int=0) -> void:
	if muted or DisplayServer.get_name() == "headless": return
	var key = "tone_%d_%d_%d" % [roundi(freq*100),roundi(duration*1000),kind]
	if not cache.has(key):
		var path="res://audio/synth/"+key+".wav"
		if ResourceLoader.exists(path): cache[key]=load(path)
	if not cache.has(key):
		var sample = AudioStreamWAV.new()
		sample.format = AudioStreamWAV.FORMAT_16_BITS
		sample.mix_rate = 22050
		var n = int(duration * 22050)
		var bytes = PackedByteArray()
		bytes.resize(n*2)
		for i in n:
			var t = float(i)/22050
			var env = minf(t*100,1.0)*pow(1.0-float(i)/n,2)
			var f = freq * (1.0 + (1.0-t/duration)*1.5 if kind == 1 else 1.0)
			var signal_value = sin(t*f*TAU)
			if kind == 2: signal_value = sin(t*f*TAU)*0.65 + sin(t*f*TAU*2)*0.2
			if kind == 3: signal_value = sin(i*127.1)*sin(i*311.7)
			bytes.encode_s16(i*2,int(signal_value*env*15000))
		sample.data = bytes
		if cache.size()>=512: cache.erase(cache.keys()[0])
		cache[key] = sample
	var bounds={"Music":Vector2i(0,8),"SFX":Vector2i(8,18),"UI":Vector2i(18,20),"Ambient":Vector2i(20,22),"Dialogue":Vector2i(22,24)}.get(bus,Vector2i(8,18))
	var chosen=null
	for index in range(bounds.x,bounds.y):
		var voice=voices[index]
		if not voice.playing:
			chosen=voice
			break
		if priority>int(voice.get_meta("priority",0)) and (chosen==null or voice.get_meta("started",0)<chosen.get_meta("started",0)): chosen=voice
	if chosen!=null:
		chosen.stop()
		chosen.stream=cache[key]
		chosen.bus=bus
		chosen.volume_db=linear_to_db(gain)
		chosen.set_meta("priority",priority)
		chosen.set_meta("started",Time.get_ticks_msec())
		chosen.play()

func weapon_shot(index: int) -> void:
	var now=Time.get_ticks_msec()
	var cooldown=180 if state.settings.reduce_repeat else 45
	if now-int(recent.get("weapon",-9999))<cooldown: return
	recent.weapon=now
	var pitches=[620,460,700,720,330,880,90,1100,220,540,980,150]
	tone(pitches[clampi(index,0,11)],0.14 if index in [6,8,11] else 0.065,2 if index in [1,5,9,10] else 1,"SFX",0.12)

func cue(name: String) -> void:
	var now=Time.get_ticks_msec()
	var cooldown={"move":240,"laser":180,"perfect":150,"unlock":500,"boss_hit":80}.get(name,0)
	if now-int(recent.get(name,-9999))<maxi(cooldown,180 if state.settings.reduce_repeat else 0): return
	recent[name]=now
	match name:
		"shot": tone(620,0.06,1,"SFX",0.13)
		"dash": tone(180,0.18,3)
		"jump": tone(420,0.12,1)
		"hit": tone(95,0.2,3,"SFX",0.4,2)
		"parry_miss": tone(260,0.09,0,"SFX",0.12)
		"double_jump": tone(660,0.16,2,"SFX",0.18)
		"parry": tone(1100,0.35,2,"SFX",0.5,2)
		"rupture": tone(65,0.9,1,"SFX",0.65,3)
		"win": tone(660,0.9,2,"SFX",0.6)
		"lose": tone(110,1.0,2,"SFX",0.6)
		"ui": tone(700,0.08,2,"UI",0.4)
		"phase": tone(220,0.7,1,"SFX",0.5)
		"shield": tone(440,0.32,2,"SFX",0.22)
		"boss_hit": tone(150,0.055,2,"SFX",0.08)
		"move": tone(85,0.04,3,"SFX",0.025)
		"perfect":
			tone(880,0.28,0,"SFX",0.25)
			tone(1320,0.38,2,"SFX",0.2)
		"laser": tone(720,0.18,0,"SFX",0.16,2)
		"unlock":
			tone(523.25,0.8,2,"UI",0.2)
			tone(783.99,0.9,2,"UI",0.18)
		"portal": tone(130.81,0.65,1,"Ambient",0.16)
		"gravity": tone(196,0.55,1,"Ambient",0.16)
		"voice": tone(340+boss*13,0.45,2,"Dialogue",0.22)

func _process(dt: float) -> void:
	beat -= dt
	if battle and narrative.is_empty():
		var current=int(combat_beat)
		if current==last_combat_step: return
		last_combat_step=current
		step=current-1
		beat=0
	elif beat > 0: return
	if not narrative.is_empty():
		beat+=0.42
		step+=1
		var melody={"normal":[0,4,7,12,11,7,4,2],"true":[0,7,14,16,12,9,7,4],"secret":[0,3,7,10,14,10,7,3]}[narrative]
		tone(164.81*pow(2.0,float(melody[step%8])/12.0),0.8,2,"Music",0.24)
		if step%4==0: tone(82.405,1.5,0,"Music",0.28)
		return
	var arrangement=arrangement_for(boss,phase)
	var bpm=bpm_for(boss,phase)
	beat += 60.0/bpm/4.0 if battle else 0.25
	step += 1
	var notes = MOTIFS[boss%15]
	var section=(step/32)%4
	var harmony=[0,5,3,7][section]
	var base = 110.0 * pow(2.0, float(boss%5+arrangement.transpose)/12.0)
	tone(base*pow(2.0,float(notes[step%8]+harmony)/12.0),arrangement.sustain,arrangement.voice,"Music",0.21)
	if step%4 == 0: tone(base*pow(2.0,harmony/12.0)/2,0.4,2,"Music",0.6)
	if step%32==0: tone(base*0.5,1.5,2,"Ambient",0.12)
	if section==3 and step%4==2: tone(base*pow(2.0,(notes[(7-step%8)]+12)/12.0),0.2,0,"Music",0.16)
	if battle:
		if step%4 == 0: tone(48,0.18,1,"Music",0.8)
		if step%8 == 4: tone(190,0.12,3,"Music",0.5)
		if phase > 1 and step%2 == 0: tone(2800,0.035,3,"Music",0.18)
		if phase > 2 and step%2==1: tone(base*4,0.09,2,"Music",0.10)
		if arrangement.counter and step%4==2: tone(base*pow(2.0,(notes[(step+3)%8]+19)/12.0),0.16,0,"Music",0.10)
		if arrangement.broken and step%8 in [3,6]: tone(160,0.07,3,"Music",0.16)
		if arrangement.half and step%8==0: tone(base*0.25,0.7,0,"Music",0.24)

static func bpm_for(index: int,stage: int) -> float:
	return [120,128,112,132,108,140,146,124,92,116,152,136,156,144,104][index%15]*arrangement_for(index,stage).tempo

static func arrangement_for(index: int,stage: int) -> Dictionary:
	var chapter=mini(3,index/3)
	var moment=clampi(stage,1,5)-1
	return {"voice":[2,0,2,1][chapter],"sustain":[0.22,0.34,0.16,0.28][chapter],"tempo":[1.0,1.04,1.08,0.92,1.16][moment],"transpose":[0,0,3,-5,7][moment],"counter":moment in [2,4],"half":moment==3,"broken":chapter>=2 or moment==4}

func shutdown() -> void:
	muted=true
	set_process(false)
	for voice in voices:
		if is_instance_valid(voice):
			voice.stop()
			voice.stream=null
	cache.clear()

func _exit_tree() -> void: shutdown()
