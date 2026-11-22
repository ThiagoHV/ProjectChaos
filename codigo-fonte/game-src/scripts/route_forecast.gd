extends RefCounted
const Balance=preload("res://resources/combat_balance.tres")
const STEP=1.0/60.0

static func platforms_at(b,at: float) -> Array:
	if b.mode!=0 or (b.platform_erase>at and b.world_warning<=at): return []
	var offset=sin(b.elapsed+at)*65 if b.index==2 or b.moving_platforms>at else 0.0
	var platforms=[Rect2(220+offset,490,200,12),Rect2(570-offset,400,160,12),Rect2(880,490,180,12)]
	for i in range(2,-1,-1):
		var erased=b.mechanics.erased.get(i,0)>at
		for event in b.world_events:
			if event.kind=="erase" and int(event.value.x)==i and at>=event.wait and at<event.wait+event.value.y: erased=true
		if erased: platforms.remove_at(i)
	return platforms

## Conservative movement witnesses: walk, fall or jump; never assumes a free dash/parry.
## Returns actual simulated positions, not an interpolated straight line through platforms.
static func path(b,target: Vector2,duration: float,obstacle: Callable=Callable()) -> PackedVector2Array:
	for event in b.world_events:
		if event.kind in ["mode","gravity"] and event.wait<=duration: return PackedVector2Array()
	var p: Vector2=b.player.p
	var v: Vector2=b.player.v
	var grounded: bool=b.player.grounded
	var coyote: float=b.player.coyote
	var jumps: int=b.player.jumps
	var jumping=false
	var out=PackedVector2Array([p])
	var upgrades=b.state.profile().upgrades
	var speed=(Balance.arena_speed if b.mode==1 else Balance.platform_speed)*(1.12 if 1 in b.state.profile().passives else 1.0)
	var left: float=b.arena_left
	var right: float=b.arena_right
	for frame in ceili(duration/STEP):
		var time=(frame+1)*STEP
		p=preload("res://scripts/platform_motion.gd").carry(p,grounded,b.gravity,platforms_at(b,frame*STEP),platforms_at(b,time))
		# The same environmental forces used before Player.update.
		if b.field_time>time and b.world_warning<=time: p+=(b.field_center-p).normalized()*75*STEP
		if b.mechanics.floor_time>time and b.mechanics.floor_warning<=time and grounded: p.x+=70*sin((b.elapsed+time)*1.1)*STEP
		for force in b.mechanics.forces:
			if time<maxf(0,force.warn) or time>maxf(0,force.warn)+force.life: continue
			p+=(force.p-p).normalized().rotated(force.rotation*(force.age+time))*force.strength*STEP
		var old=p
		var direction=(target-p).normalized() if b.mode==1 else Vector2(signf(target.x-p.x),0)
		if time<0.15 or p.distance_to(target)<speed*STEP: direction=Vector2.ZERO
		if grounded: coyote=Balance.coyote_time
		else: coyote=maxf(0,coyote-STEP)
		if b.player.dash_time>time: pass
		elif b.mode==1: v=v.move_toward(direction*speed,Balance.acceleration*STEP)
		else:
			v.x=move_toward(v.x,direction.x*speed,(Balance.acceleration if direction.x!=0 else Balance.friction)*STEP*(1.25 if "air" in upgrades and not grounded else 1.0))
			v.y+=Balance.gravity*STEP*b.gravity*float(b.custom.get("gravity_scale",1.0))
			if not jumping and time>=0.15 and (p.y-target.y)*b.gravity>10:
				if coyote>0 or ("jump" in upgrades and jumps<2):
					v.y=-Balance.jump_speed*b.gravity
					jumps+=1
					coyote=0
					jumping=true
			if not jumping and v.y*b.gravity < -Balance.jump_cut_speed: v.y=-Balance.jump_cut_speed*b.gravity
		p+=v*STEP
		if b.force_time>time: p.x+=b.force_dir*90*STEP
		grounded=false
		if b.mode==0:
			if (b.gravity>0 and p.y>=607) or (b.gravity<0 and p.y<=153):
				p.y=607 if b.gravity>0 else 153
				v.y=0
				grounded=true
			for platform in platforms_at(b,time):
				if p.x<=platform.position.x-8 or p.x>=platform.end.x+8: continue
				if b.gravity>0 and v.y>=0 and old.y+12<=platform.position.y+4 and p.y+12>=platform.position.y:
					p.y=platform.position.y-12; v.y=0; grounded=true
				elif b.gravity<0 and v.y<=0 and old.y-12>=platform.end.y-4 and p.y-12<=platform.end.y:
					p.y=platform.end.y+12; v.y=0; grounded=true
		if grounded: jumps=0; jumping=false
		var inset=180.0 if b.shrink_time>time and b.shrink_delay<=time else float(b.custom.get("arena",0))*80
		left=move_toward(left,60+inset,100*STEP)
		right=move_toward(right,1220-inset,100*STEP)
		p=p.clamp(Vector2(left+12,153),Vector2(right-12,607))
		if obstacle.is_valid() and obstacle.call(p,time): return PackedVector2Array()
		out.append(p)
	return out
