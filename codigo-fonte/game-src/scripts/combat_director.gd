extends RefCounted
## Deterministic context selection and conservative checks on newly scheduled hazards.
## Uses movement witnesses and branching projectile forecasts.
## Unknown future emissions and future player inputs remain outside the forecast.
var recent: Array=[]
var deferred_groups=0
var rejected_groups=0
var last_safe=Vector2.INF
var projectile_grid: Array=[]
var prediction_complete=true
var prediction_limited=0
var last_path=PackedVector2Array()
var last_target=Vector2.INF
var forecast_tracks=0
var salvos_deferred=0
var salvos_rejected=0
var last_salvo_check=-10.0
var reviewed_serial=0
var pending_serial=-1
var dependent_shots: Array=[]
var audit: Dictionary={}
var incidents: Array=[]
var salvo_checks=0
var broadphase_skips=0

func note(b,kind: String,outcome: String,count: int) -> void:
	var id=b.recorded_attack if not b.recorded_attack.is_empty() else "auxiliary"
	if not audit.has(id): audit[id]={}
	var key=kind+"_"+outcome
	audit[id][key]=int(audit[id].get(key,0))+1
	if outcome=="accepted": return
	incidents.append({"attack":id,"kind":kind,"outcome":outcome,"count":count,"time":b.elapsed,"boss":b.index,"phase":b.phase,"difficulty":b.state.difficulty,"position":str(b.player.p),"velocity":str(b.player.v),"mode":b.mode,"gravity":b.gravity,"jumps":b.player.jumps,"charges":b.player.charges,"dash_time":b.player.dash_time,"forecast_complete":prediction_complete,"custom":b.custom.duplicate(true)})
	if incidents.size()>24: incidents.pop_front()

func choose(b,choices: Array):
	choices=choices.filter(func(a):
		if preload("res://scripts/combination_plans.gd").has_plan(a.display_name) and (not b.world_events.is_empty() or b.shrink_time>0 or b.mechanics.invert_time>0): return false
		if (56 in a.patterns or 60 in a.patterns or 78 in a.patterns) and not b.world_events.is_empty(): return false
		if 55 in a.patterns and b.shrink_time>0: return false
		if 47 in a.patterns and b.mode!=0: return false
		return true)
	if choices.is_empty(): return null
	var selected=choices[0]
	var best=-INF
	for i in choices.size():
		var a=choices[i]
		var score=float((i+b.attack_index)%choices.size())*0.1
		if a.identifier not in recent: score+=8
		if not recent.is_empty() and recent[-1]==a.identifier: score-=10
		var distance=b.player.p.distance_to(b.boss_pos)
		if 43 in a.patterns or 22 in a.patterns: score+=2 if distance>450 else 0
		if 6 in a.patterns or 18 in a.patterns: score+=2 if distance<320 else 0
		if 46 in a.patterns: score+=2 if b.mode==0 and b.player.grounded else -3
		if 47 in a.patterns and b.platforms.is_empty(): score-=6
		if (56 in a.patterns or 60 in a.patterns) and not b.world_events.is_empty(): score-=20
		if 55 in a.patterns and b.shrink_time>0: score-=20
		if score>best: best=score; selected=a
	recent.append(selected.identifier)
	if recent.size()>3: recent.pop_front()
	return selected

func blocked(b,p: Vector2,at: float) -> bool:
	if not projectile_grid.is_empty():
		var frame=clampi(roundi(at/0.05),0,projectile_grid.size()-1)
		var cell=Vector2i(floori(p.x/64),floori(p.y/64))
		for circle in projectile_grid[frame].get(cell,[]):
			if b.distance_segment(p,circle.a,circle.p)<circle.r: return true
	for h in b.hazards:
		if not h.get("harmful",true): continue
		var warning=maxf(0,h.warn)
		if at<warning or at>warning+h.life: continue
		var active_age=maxf(0,at-warning)
		match h.kind:
			"laser":
				var endpoint: Vector2=h.end
				if h.has("omega"): endpoint=h.p+(h.end-h.p).rotated(h.omega*active_age)
				if h.has("swing"): endpoint=h.p+h.base.rotated(sin((h.age+active_age)*2)*h.swing)
				if b.distance_segment(p,h.p,endpoint)<h.r/2+12: return true
			"rect":
				var rect: Rect2=h.rect
				if h.get("moving_platform",false): rect.position.x=220+sin(b.elapsed+at)*65
				if rect.grow(12).has_point(p): return true
			"zone":
				if p.distance_to(h.p)<(minf(220,h.r+h.grow*active_age) if h.has("grow") else h.r)+12: return true
			"void":
				var center=h.origin+Vector2(sin((h.age+active_age)*0.7)*65,0)
				if p.distance_to(center)>h.r-12: return true
			_:
				if p.distance_to(h.p+h.get("v",Vector2.ZERO)*active_age)<h.r+12: return true
	return false

func route_clear(b,p: Vector2,time: float) -> bool:
	if not prediction_complete or time+0.25>3.0: return false
	var path=preload("res://scripts/route_forecast.gd").path(b,p,time+0.25,func(position,at): return blocked(b,position,at))
	if path.is_empty(): return false
	# Homing and magnetic response must follow this candidate's positions, not a static NEX.
	for shot in dependent_shots:
		var result=preload("res://scripts/forecast.gd").trace(shot,b,time+0.25,true,64,path)
		if not result.complete: return false
		for track in result.tracks:
			for index in range(1,track.points.size()):
				if not track.active[index]: continue
				var first=clampi(roundi(track.times[index-1]*60),0,path.size()-1)
				var last=clampi(roundi(track.times[index]*60),0,path.size()-1)
				var relative_a: Vector2=track.points[index-1]-path[first]
				var relative_z: Vector2=track.points[index]-path[last]
				if b.distance_segment(Vector2.ZERO,relative_a,relative_z)<track.radius+12: return false
	last_path=path
	return true

func safe_route(b,time: float) -> Vector2:
	last_path=PackedVector2Array()
	last_target=Vector2.INF
	if route_clear(b,b.player.p,time):
		last_target=b.player.p
		return last_path[-1]
	var ys=[190.0,260.0,330.0,400.0,470.0,540.0,600.0] if b.mode==1 else [b.player.p.y,607.0 if b.gravity>0 else 153.0,b.player.p.y-b.gravity*80]
	var candidates=[]
	for y in ys:
		for x in range(0,9): candidates.append(Vector2(lerpf(b.arena_left+25,b.arena_right-25,x/8.0),clampf(y,155,605)))
	candidates.sort_custom(func(a,c): return a.distance_squared_to(b.player.p)<c.distance_squared_to(b.player.p))
	for point in candidates:
		if route_clear(b,point,time):
			last_target=point
			return last_path[-1]
	return Vector2.INF

func review(b,first: int) -> void:
	if first>=b.hazards.size(): return
	var warning=0.0
	for i in range(first,b.hazards.size()): warning=maxf(warning,b.hazards[i].warn)
	forecast_projectiles(b,minf(3,warning+1.0))
	last_safe=safe_route(b,warning+0.05)
	if last_safe!=Vector2.INF: note(b,"hazard","accepted",b.hazards.size()-first); return
	# Recheck before accepting extra warning; a completely blocked arena remains rejected.
	for i in range(first,b.hazards.size()): b.hazards[i].warn+=0.65
	forecast_projectiles(b,minf(3,warning+1.65))
	last_safe=safe_route(b,warning+0.7)
	if last_safe!=Vector2.INF: deferred_groups+=1; note(b,"hazard","deferred",b.hazards.size()-first); return
	note(b,"hazard","rejected",b.hazards.size()-first)
	while b.hazards.size()>first: b.hazards.pop_back()
	rejected_groups+=1

func forecast_projectiles(b,horizon: float) -> void:
	projectile_grid.clear()
	dependent_shots.clear()
	prediction_complete=true
	forecast_tracks=0
	for i in ceili(horizon/0.05)+1: projectile_grid.append({})
	# Fail closed before expensive work under extreme custom density.
	if b.bullets.size()>192:
		prediction_complete=false
		prediction_limited+=1
		return
	var samples=0
	for shot in b.bullets:
		if not shot.get("harmful",true): continue
		if shot.kind=="seek" or b.magnet_time>0:
			dependent_shots.append(shot)
			if dependent_shots.size()>24: prediction_complete=false; break
			continue
		# Keep splitting, accelerating and reflected shots even when their initial velocity is small.
		var reach=maxf(450,shot.v.length())+400
		if shot.p.distance_to(b.player.p)>reach*horizon+180: continue
		var result=preload("res://scripts/forecast.gd").trace(shot,b,horizon,true)
		if not result.complete: prediction_complete=false; break
		forecast_tracks+=result.tracks.size()
		for track in result.tracks:
			samples+=track.points.size()
			if samples>18000: prediction_complete=false; break
			for point in range(1,track.points.size()):
				if not track.active[point]: continue
				var a: Vector2=track.points[point-1]
				var p: Vector2=track.points[point]
				var radius=track.radius+12
				var segment={"a":a,"p":p,"r":radius}
				var from=Vector2i(floori((minf(a.x,p.x)-radius)/64),floori((minf(a.y,p.y)-radius)/64))
				var to=Vector2i(floori((maxf(a.x,p.x)+radius)/64),floori((maxf(a.y,p.y)+radius)/64))
				var first=clampi(floori(track.times[point-1]/0.05),0,projectile_grid.size()-1)
				var last=clampi(ceili(track.times[point]/0.05),0,projectile_grid.size()-1)
				for frame in range(first,last+1):
					for x in range(from.x,to.x+1):
						for y in range(from.y,to.y+1):
							var cell=Vector2i(x,y)
							if not projectile_grid[frame].has(cell): projectile_grid[frame][cell]=[]
							projectile_grid[frame][cell].append(segment)
			if not prediction_complete: break
		if not prediction_complete: break
	if not prediction_complete: prediction_limited+=1

func review_salvo(b,serial: int) -> void:
	# Serial watermark retains births across the throttle interval and auxiliary emitters.
	if b.spawn_serial>serial:
		pending_serial=serial if pending_serial<0 else mini(pending_serial,serial)
	if pending_serial<0 or b.elapsed-last_salvo_check<0.25: return
	var first_serial=pending_serial
	var added=b.bullets.filter(func(shot): return shot.get("spawn_id",0)>first_serial and shot.get("harmful",true))
	pending_serial=-1
	reviewed_serial=b.spawn_serial
	last_salvo_check=b.elapsed
	if added.is_empty(): return
	if not added.any(func(shot): return shot.p.distance_to(b.player.p)<maxf(500,shot.v.length()*1.05+100)):
		broadphase_skips+=1
		return
	salvo_checks+=1
	forecast_projectiles(b,1.6)
	last_safe=safe_route(b,0.8)
	if last_safe!=Vector2.INF: note(b,"salvo","accepted",added.size()); return
	for shot in added:
		shot.delay=maxf(shot.delay,shot.age+0.65)
		shot.life+=0.65
	forecast_projectiles(b,1.6)
	last_safe=safe_route(b,0.8)
	if last_safe!=Vector2.INF:
		salvos_deferred+=1
		note(b,"salvo","deferred",added.size())
		return
	note(b,"salvo","rejected",added.size())
	discard_salvo(b,first_serial)
	salvos_rejected+=1

func discard_salvo(b,first_serial: int) -> void:
	# Stable compaction avoids dictionary membership scans and repeated array shifts.
	# Keep pre-existing shots and harmless effects even when new births are interleaved.
	var kept=0
	for shot in b.bullets:
		if shot.get("spawn_id",0)>first_serial and shot.get("harmful",true):
			b.pool.release(shot)
		else:
			b.bullets[kept]=shot
			kept+=1
	b.bullets.resize(kept)
