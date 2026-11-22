extends RefCounted
## Shared movement; collision and side effects belong to Battle.
static func advance(s: Dictionary,dt: float,b,children: Array,future: float=0.0,target: Vector2=Vector2.INF) -> void:
	if target==Vector2.INF: target=b.player.p
	# Constant-velocity fast path, preserving the same arming and lifetime rules.
	if s.kind in ["circle","triangle","square"] and b.slow_time<=future and b.enemy_time==1 and b.magnet_time<=future and not s.get("mirror",false) and not s.has("replay") and not s.has("rewind"):
		s.age+=dt
		s.life-=dt
		if s.age>=s.delay: s.p+=s.v*dt
		return
	var child_start=children.size()
	var delta = dt*(0.3 if b.slow_time>future and (b.slow_radius<=0 or s.p.distance_to(b.slow_center)<=b.slow_radius) else 1.0)*(b.enemy_time if future==0 or b.enemy_time_left>future else 1.0)
	s.age += dt
	s.life -= dt
	var old: Vector2 = s.p
	match s.kind:
		"seek":
			if s.age < s.get("seek_duration",1.1): s.v = s.v.lerp((target-s.p).normalized()*s.v.length(),minf(1,delta*float(s.get("seek_turn",1.6))))
		"curve": s.v = s.v.rotated(delta*s.turn)
		"sine": s.v=s.v.rotated(sin(s.age*s.get("frequency",5.0))*delta*2.5)
		"tri_wave": s.v=s.v.rotated((1 if int(s.age*5)%2==0 else -1)*delta*2.0)
		"accelerated": s.v=s.v.normalized()*clampf(s.v.length()+s.accel*delta,50,450)
		"trail":
			if s.age>=s.delay and int(s.age*5)!=int((s.age-dt)*5):
				children.append([s.p,Vector2.ZERO,"circle",0])
		"explosive","recursive":
			s.v=s.v.rotated(delta*float(s.get("branch_turn",0)))
			if s.age>=maxf(1.0,s.delay+0.1):
				var n=8 if s.kind=="explosive" else 3
				for j in n:
					var velocity=Vector2.from_angle(j*TAU/n)*150 if n==8 else s.v.rotated((j-1)*0.45)/b.attack_speed*1.2
					children.append([s.p,velocity,"recursive" if s.depth>1 else "triangle",maxi(0,s.depth-1)])
				s.life=0
		"zigzag":
			if s.age > 0.9 and s.age-dt<=0.9: s.v = s.v.rotated(0.55)
		"split":
			if s.age >= maxf(0.95,s.delay+0.1):
				for j in 3: children.append([s.p,s.v.rotated((j-1)*0.45)/b.attack_speed*1.35,"triangle",0])
				s.life = 0
	var frozen = s.kind == "frozen" and s.age>0.35 and s.age<1.25
	if s.has("replay"):
		if s.replay_warning>0: s.replay_warning-=dt
		elif not s.replay.is_empty():
			s["sample_clock"]=s.get("sample_clock",0.0)+dt*60
			while s.sample_clock>=1 and not s.replay.is_empty(): s.p=s.replay.pop_front(); s.sample_clock-=1
		else: s.life=0
	elif s.has("rewind"):
		if s.rewind_warning>0: s.rewind_warning-=dt
		elif not s.rewind.is_empty():
			s["sample_clock"]=s.get("sample_clock",0.0)+dt*60
			while s.sample_clock>=1 and not s.rewind.is_empty(): s.p=s.rewind.pop_back(); s.sample_clock-=1
		else: s.life=0
	elif s.kind=="lattice":
		s.p=s.anchor+s.offset.rotated(maxf(0,s.age-s.delay)*s.omega)
	elif s.kind=="orbital" and s.age<s.get("release_at",2.0):
		s.orbit_angle+=delta*float(s.get("orbit_speed",1.4))
		s.p=s.anchor+Vector2.from_angle(s.orbit_angle)*s.orbit_radius
		s.v=Vector2.from_angle(s.orbit_angle)*160
	elif not frozen and s.age>=s.delay: s.p += s.v*delta
	if s.get("mirror",false) and s.bounces<int(s.get("reflection_limit",3)):
		for mirror in b.mechanics.mirrors:
			if mirror.life<=future: continue
			var tangent=Vector2.from_angle(mirror.angle+mirror.omega*future)*mirror.length/2
			var point=Geometry2D.segment_intersects_segment(old,s.p,mirror.center-tangent,mirror.center+tangent)
			if point is Vector2:
				s.v=s.v.bounce(tangent.normalized().orthogonal())
				s.p=point+s.v.normalized()*2
				s.bounces+=1
				break
	if b.magnet_time>future and s.p.distance_to(target)<150:
		s.v=s.v.move_toward((s.p-target).normalized()*220,500*dt)
	if s.kind == "bounce" and s.bounces<int(s.get("reflection_limit",2)):
		if s.p.x<65 or s.p.x>1215: s.v.x *= -1; s.bounces += 1
		if s.p.y<145 or s.p.y>615: s.v.y *= -1; s.bounces += 1

	# Descendants inherit explicit collision policy and tint; forecasts use this same metadata.
	if children.size()>child_start:
		var inherited={}
		for key in ["harmful","color","branch_turn"]:
			if s.has(key): inherited[key]=s[key]
		for index in range(child_start,children.size()): children[index].append(inherited)
