extends RefCounted
## Normalize nested user data before any result screen can consume it.
const RANKS=["D","C","B","A","S","S+"]

static func number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)>=0

static func record_key(key: Variant) -> bool:
	if not key is String: return false
	var parts=key.split("_")
	if parts.size()!=3: return false
	for part in parts:
		if not part.is_valid_int(): return false
	return int(parts[0]) in range(15) and int(parts[1]) in range(6) and int(parts[2]) in [0,1]

static func clean(profile: Dictionary) -> void:
	var records={}
	for key in profile.records:
		var record=profile.records[key]
		if not record_key(key) or not record is Dictionary: continue
		if not number(record.get("time")) or not number(record.get("damage")): continue
		records[key]={"time":float(record.time),"damage":float(record.damage),"rank":record.get("rank","D") if record.get("rank") in RANKS else "D"}
	profile.records=records
	for field in ["best_ranks","best_damage","best_combo"]:
		var valid={}
		for key in profile[field]:
			var value=profile[field][key]
			if not record_key(key) or not number(value): continue
			valid[key]=clampi(int(value),0,5) if field=="best_ranks" else float(value) if field=="best_damage" else int(value)
		profile[field]=valid
	var attempts={}
	for key in profile.best_attempts:
		var record=profile.best_attempts[key]
		if not record_key(key) or not record is Dictionary: continue
		if not number(record.get("hp")) or not number(record.get("time")) or not number(record.get("phase")): continue
		attempts[key]={"hp":clampf(float(record.hp),0,1),"time":float(record.time),"phase":clampi(int(record.phase),1,6)}
	profile.best_attempts=attempts
	var history=[]
	for item in profile.history:
		if not item is Dictionary: continue
		var valid=true
		for key in ["boss","difficulty","time","damage","combo","precision","parries","dodges"]:
			if not number(item.get(key)): valid=false
		if not valid: continue
		if item.boss!=int(item.boss) or int(item.boss) not in range(15) or item.difficulty!=int(item.difficulty) or int(item.difficulty) not in range(6): continue
		if not item.get("won") is bool or not item.get("assisted") is bool: continue
		var row=item.duplicate(true)
		row.rank=row.get("rank","D") if row.get("rank") in RANKS else "D"
		row.date=str(row.get("date","")).left(32)
		row.precision=clampf(float(row.precision),0,1)
		history.append(row)
	profile.history=history.slice(maxi(0,history.size()-100))
	profile.endings=profile.endings.filter(func(value): return value in ["normal","true","secret"])
	if profile.ending_choice not in ["","RECONSTRUIR A ORDEM","LIBERTAR OS NÚCLEOS","UNIR ORDEM E POSSIBILIDADE"]: profile.ending_choice=""
	var chapters={}
	for key in profile.chapter_failures:
		if str(key) in ["0","1","2","3"] and number(profile.chapter_failures[key]): chapters[str(key)]=int(profile.chapter_failures[key])
	profile.chapter_failures=chapters
