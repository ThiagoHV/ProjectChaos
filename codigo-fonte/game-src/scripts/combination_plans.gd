extends RefCounted
## Fixed sequences with explicit separation. The director still checks actual positions.
## These contracts specify compatibility, not a universal proof of dodgeability.
const PLANS={
	"MULTI-BOSS PATTERN":[[0.0,"form"],[1.3,"orbit"],[3.0,"light"]],
	"FINAL ENTROPY":[[0.0,"platform_return"],[1.1,"wave"],[2.6,"branch"],[4.6,"zones"]],
	"ABSOLUTE COLLAPSE":[[0.0,"form"],[1.4,"orbit"],[3.2,"reflection"]],
	"INFINITE SHIFT":[[0.0,"free"],[1.8,"orbit"],[3.7,"platform_return"],[5.2,"wave"]],
	"FINAL VECTOR":[[0.0,"force"],[1.6,"form"],[3.3,"corridor"]],
	"FATAL GLITCH":[[0.0,"free"],[1.8,"clone"],[3.5,"light"]],
	"INFINITE GEOMETRY":[[0.0,"branch"],[2.6,"hexagon"],[4.2,"corridor"]],
	"TOTAL ECLIPSE":[[0.0,"dual"],[1.7,"orbit"],[3.4,"light"]],
	"FINAL ANALYSIS":[[0.0,"memory"],[1.6,"corridor"],[3.5,"clone"]]
}

static func has_plan(name: String) -> bool:
	return PLANS.has(name)

static func apply(e,b) -> bool:
	if not has_plan(e.spec.display_name): return false
	for index in PLANS[e.spec.display_name].size():
		var item=PLANS[e.spec.display_name][index]
		var key="plan_"+str(index)
		if not e.signature.once(e,key,item[0]): continue
		# Cleanup at authored interludes, before the next separately announced threat.
		if index>0: b.clear_bullets(); b.hazards.clear(); b.mechanics.forces.clear()
		var o: Vector2=b.boss_pos
		match item[1]:
			"form": e.signature.fan(e,b,o,5,180,"triangle")
			"orbit": e.signature.ring(e,b,o,16,140,(e.target-o).angle()-TAU/16,"circle",4)
			"light": e.beam(b,o,o+(e.target-o).normalized()*1300,0,1.1,0.5)
			"reflection": e.signature.mirror_beam(e,b)
			"platform":
				if b.mode!=0: b.queue_world("mode",Vector2.ZERO,0.9)
				e.signature.wave(b,1.3)
			"wave": e.signature.wave(b,0.8)
			"branch":
				for side in [-1,1]:
					var p=Vector2(640+side*430,230)
					e.bullet(b,p,Vector2(-side*90,25),"recursive",true,10,{"depth":1,"delay":0.65})
			"zones":
				for side in [-1,1]: b.zone(Vector2(clampf(e.target.x+side*180,140,1140),400),60,1.0,0.45)
			"free": b.queue_world("mode",Vector2.ONE,1.2)
			"platform_return": b.queue_world("mode",Vector2.ZERO,1.0)
			"force": b.mechanics.force_at(o,1.0,1.2,40)
			"corridor":
				var center=clampf(e.target.y,250,500)
				b.rect_zone(Rect2(420,140,65,maxf(0,center-220)),1.1,0.6)
				b.rect_zone(Rect2(420,center+80,65,620-center-80),1.1,0.6)
			"clone":
				for i in 3:
					var p=Vector2(280+i*350,240)
					b.emitters.append({"p":p,"life":1.3,"false":i!=1,"sides":5})
					if i==1: e.signature.fan(e,b,p,3,170,"square")
			"hexagon": e.signature.polygon_ring(e,b,6,45,130,PI/6)
			"dual":
				for side in [-1,1]:
					var p=Vector2(640+side*270,270)
					e.bullet(b,p,(e.target-p).normalized()*150,"curve",side==1,9,{"turn":side*0.5})
			"memory":
				var p: Vector2=e.target
				if b.position_history.size()>60: p=b.position_history[b.position_history.size()-60]
				b.zone(p,65,1.1,0.4)
	return true
