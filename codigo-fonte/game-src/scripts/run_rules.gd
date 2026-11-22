extends RefCounted
const Library=preload("res://scripts/boss_library.gd")

static func infinite_wave(wave: int) -> Dictionary:
	wave=maxi(1,wave)
	var boss=12 if wave%10==0 else (1 if wave==1 else (wave-1)%12)
	var phase=mini(Library.phases(boss),1+(wave-1)/12)
	return {"boss":boss,"phase":phase,"endless":wave%10!=0,"arena":1 if wave>=6 else 0,"extra_patterns":wave>=15,"alternate":wave>=20,"hp_scale":1+minf(2,wave*0.06),"speed_scale":1+minf(0.8,(wave-1)*0.025),"density_scale":1+minf(0.8,(wave-1)*0.03)}

static func record(profile: Dictionary,kind: String,order: Array,difficulties: Array,assisted: bool,value: float,score: int=0) -> void:
	var levels=difficulties.duplicate()
	levels.sort()
	var key=kind+":"+JSON.stringify(order)+":"+JSON.stringify(levels)+":"+str(int(assisted))
	var previous=profile.run_records.get(key,{})
	var improves=previous.is_empty() or (value<previous.value if kind=="rush" else value>previous.value)
	if improves:
		profile.run_records[key]={"kind":kind,"order":order.duplicate(),"difficulties":levels,"assisted":assisted,"value":value,"score":score}

static func infinite_reward(base: float,maximum: float,hp: float,upgrade: int,difficulty: int) -> Dictionary:
	var cap=1.0 if difficulty==5 else base+60
	var extra_dash=upgrade==1 and maximum>=cap
	var next_max=clampf(maximum+(15 if upgrade==1 else 0),1,cap)
	return {"max_hp":next_max,"hp":minf(next_max,hp+(40 if upgrade==0 else 10)),"extra_dash":extra_dash}
