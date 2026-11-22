extends RefCounted

static func defaults() -> Dictionary:
	return {"damage":1.0,"frequency":1.0,"density":1.0,"energy":100.0,"rupture":0.0,"dashes":2,"arena":0,"gravity_scale":1.0,"movement":0,"time_limit":0.0,"inverted_gravity":false,"no_parry":false,"no_rupture":false,"slow_dash":false,"alternate":false,"extra_patterns":false,"disabled_attacks":[],"hitboxes":false,"trajectories":false}

static func clean(value: Variant) -> Dictionary:
	var out=defaults()
	out["repeat"]=false
	if not value is Dictionary: return out
	for key in out:
		if not value.has(key): continue
		if out[key] is bool:
			if value[key] is bool: out[key]=value[key]
		elif out[key] is float or out[key] is int:
			if (value[key] is float or value[key] is int) and is_finite(float(value[key])): out[key]=value[key]
		elif out[key] is Array and value[key] is Array: out[key]=value[key].duplicate()
	for key in ["damage","frequency","density","gravity_scale"]: out[key]=clampf(float(out[key]),0.25,2.0)
	for key in ["energy","rupture"]: out[key]=clampf(float(out[key]),0,100)
	out.dashes=clampi(int(out.dashes),1,4)
	out.arena=clampi(int(out.arena),0,2)
	out.movement=clampi(int(out.movement),0,2)
	out.time_limit=clampf(float(out.time_limit),0,600)
	var attacks=[]
	for id in out.disabled_attacks:
		if id is String and id.length()<100 and id not in attacks: attacks.append(id)
	out.disabled_attacks=attacks
	return out
