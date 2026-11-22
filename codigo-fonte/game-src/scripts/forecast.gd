extends RefCounted
## Read-only forecasts use the same 60 Hz movement as live projectiles.
## Homing uses the observed position, never future player inputs.
const Motion=preload("res://scripts/projectile_motion.gd")
const Pool=preload("res://scripts/projectile_pool.gd")
const Balance=preload("res://resources/combat_balance.tres")
const STEP=1.0/60.0

static func armed(s: Dictionary) -> bool:
	return s.get("harmful",true) and s.age>=s.delay and s.get("rewind_warning",0)<=0 and s.get("replay_warning",0)<=0

static func trace(shot: Dictionary,b,horizon: float=1.0,branches: bool=true,limit: int=64,witness: PackedVector2Array=PackedVector2Array()) -> Dictionary:
	if shot.kind in ["circle","triangle","square"] and armed(shot) and not shot.has("replay") and not shot.has("rewind") and not shot.get("mirror",false) and b.slow_time<=0 and b.enemy_time==1 and b.magnet_time<=0:
		return linear_trace(shot,horizon)
	var queue=[{"shot":shot.duplicate(true),"born":0}]
	var tracks=[]
	var complete=true
	var end=ceili(clampf(horizon,0.05,3.0)/STEP)
	var pool=Pool.new()
	var cursor=0
	while cursor<queue.size():
		var item=queue[cursor]
		cursor+=1
		var s: Dictionary=item.shot
		var points=PackedVector2Array([s.p])
		var times=PackedFloat32Array([item.born*STEP])
		var active=PackedByteArray([int(armed(s))])
		var children: Array=[]
		for step in range(item.born+1,end+1):
			children.clear()
			var target: Vector2=b.player.p if witness.is_empty() else witness[mini(step,witness.size()-1)]
			Motion.advance(s,STEP,b,children,step*STEP,target)
			if branches:
				for child in children:
					if queue.size()>=limit: complete=false; break
					var next=pool.acquire(child[0],child[1]*b.attack_speed,child[2],child[2]=="triangle",6)
					next.depth=child[3]
					if child.size()>4: next.merge(child[4],true)
					if child[1]==Vector2.ZERO: next.life=1.0
					if child[0].distance_to(b.player.p)<61: next.delay=Balance.close_spawn_warning
					queue.append({"shot":next,"born":step})
			var dead=s.life<=0 or s.p.x<20 or s.p.x>1260 or s.p.y<100 or s.p.y>660
			if (step-item.born)%3==0 or dead or step==end:
				points.append(s.p)
				times.append(step*STEP)
				active.append(int(armed(s)))
			if dead: break
		tracks.append({"points":points,"times":times,"active":active,"radius":s.r})
	return {"tracks":tracks,"complete":complete}

static func path(shot: Dictionary,b,horizon: float=1.0) -> PackedVector2Array:
	return trace(shot,b,horizon,false).tracks[0].points

## Equivalent constant-velocity fast path; parity with live movement is regression-tested.
static func linear_trace(shot: Dictionary,horizon: float) -> Dictionary:
	var position: Vector2=shot.p
	var displacement: Vector2=shot.v*STEP
	var life: float=shot.life
	var points=PackedVector2Array([position])
	var times=PackedFloat32Array([0])
	var active=PackedByteArray([1])
	var end=ceili(clampf(horizon,0.05,3.0)/STEP)
	for frame in range(1,end+1):
		position+=displacement
		life-=STEP
		var dead=life<=0 or position.x<20 or position.x>1260 or position.y<100 or position.y>660
		if frame%3==0 or dead or frame==end:
			points.append(position)
			times.append(frame*STEP)
			active.append(1)
		if dead: break
	return {"complete":true,"tracks":[{"points":points,"times":times,"active":active,"radius":shot.r}]}
