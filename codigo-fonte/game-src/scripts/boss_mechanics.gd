extends RefCounted
var mirrors: Array=[]
var archived_paths: Array=[]
var decision=0.0
var forms: Array=[]
var form_phase=-1
var forces: Array=[]
var invert_warning=0.0
var invert_time=0.0
var floor_warning=0.0
var floor_time=0.0
var scenery_spin=0.0
var countdown=0.0
var charge=0.0
var parry_window=0.0
var history: Array=[]
var erased: Dictionary={}

func sync_forms(b) -> void:
	if form_phase==b.phase: return
	form_phase=b.phase
	forms.clear()
	forces.clear()
	erased.clear()
	invert_time=0
	invert_warning=0
	floor_time=0
	scenery_spin=0
	parry_window=0
	charge=0
	countdown=0
	var count=3 if b.index==0 and b.phase==2 else 2 if b.index==1 and b.phase==3 else 0
	for i in count:
		var reserve=b.boss_max*0.35 if b.index==0 and not b.custom.get("lock_phase",false) else 0.0
		var hp=maxf(0,b.boss_hp-reserve)/count
		forms.append({"p":Vector2(300+i*330,300),"hp":hp,"max_hp":hp,"radius":30.0 if count==3 else 43.0})

func form_position(b,i: int) -> Vector2:
	if b.state.difficulty>=4:
		# The same independently damageable forms reorganize; their HP/hitboxes
		# are unchanged and both formations leave the arena margins open.
		if b.index==0:
			return Vector2(640,300)+Vector2(cos(b.elapsed*0.35+i*TAU/3)*300,sin(b.elapsed*0.35+i*TAU/3)*100)
		return Vector2(640,320)+Vector2(cos(b.elapsed*0.4+i*PI)*260,sin(b.elapsed*0.4+i*PI)*110)
	if b.index==0: return Vector2(290+i*335,270+sin(b.elapsed*0.8+i*TAU/3)*65)
	return Vector2(430+i*420,300+sin(b.elapsed*0.6+i*PI)*90)

func force_at(p: Vector2,warning: float,life: float,strength: float,rotation: float=0) -> void:
	forces.append({"p":p,"warn":warning,"life":life,"strength":strength,"rotation":rotation,"age":0.0})

func intercept(b,shot: Dictionary,old: Vector2) -> bool:
	if b.index!=13 or parry_window<=0 or b.stage=="stunned": return false
	if b.distance_segment(b.boss_pos,old,shot.p)>68+shot.r: return false
	var reflected=b.add_bullet(b.boss_pos,(b.player.p-b.boss_pos).normalized()*230,"square",true,8)
	if not reflected.is_empty(): reflected.damage=18
	b.ripple(b.boss_pos,Color("f4ca66"),85)
	b.audio.cue("parry")
	parry_window=0
	return true

func remember(shot: Dictionary) -> void:
	if shot.get("path",[]).size()<12 or shot.has("rewind"): return
	archived_paths.append(shot.path.duplicate())
	if archived_paths.size()>24: archived_paths.pop_front()

func reverse(b) -> void:
	var count=0
	for shot in b.bullets:
		if shot.get("path",[]).size()>12 and count<40:
			shot["rewind"]=shot.path.duplicate()
			shot["rewind_warning"]=0.9
			shot.life=3.5
			count+=1
	if count==0:
		for path in archived_paths:
			var shot=b.add_bullet(path[-1],Vector2.ZERO,"frozen",false,7)
			if shot.is_empty(): break
			shot["rewind"]=path.duplicate()
			shot["rewind_warning"]=0.9
			shot.life=3.5
	b.message="MEMÓRIA TEMPORAL · TRAJETÓRIAS INVERTIDAS"
	b.message_time=2

func reflected_laser(b,rotating: bool) -> void:
	mirrors.clear()
	for i in 3:
		var center=Vector2(340+i*290,270+(i%2)*200)
		var angle=0.5+i*0.8+sin(b.elapsed*0.4)*0.5
		mirrors.append({"center":center,"angle":angle,"length":180.0,"life":4.0,"omega":0.22 if rotating else 0.0})
	var direction=(mirrors[1].center-b.boss_pos).normalized()
	var paths=trace(b.boss_pos,direction,mirrors)
	for path in paths: b.laser(path[0],path[1],1.2,1.0,10)

static func trace(origin: Vector2,direction: Vector2,surfaces: Array,limit: int=3) -> Array:
	var result=[]
	var start=origin
	var ray=direction.normalized()
	for bounce in clampi(limit,0,6)+1:
		var end=start+ray*1600
		var nearest=end
		var normal=Vector2.ZERO
		var distance=1600.0
		for mirror in surfaces:
			var tangent=Vector2.from_angle(mirror.angle)
			var a=mirror.center-tangent*mirror.length/2
			var z=mirror.center+tangent*mirror.length/2
			var point=Geometry2D.segment_intersects_segment(start,end,a,z)
			if point is Vector2 and start.distance_to(point)>0.5 and start.distance_to(point)<distance:
				distance=start.distance_to(point)
				nearest=point
				normal=tangent.orthogonal()
		result.append([start,nearest])
		if normal==Vector2.ZERO: break
		ray=ray.bounce(normal)
		start=nearest+ray*1.0
	return result

func update(dt: float,b) -> void:
	sync_forms(b)
	for i in forms.size(): forms[i].p=form_position(b,i)
	countdown=maxf(0,countdown-dt)
	charge=maxf(0,charge-dt)
	parry_window=maxf(0,parry_window-dt)
	if invert_warning>0: invert_warning=maxf(0,invert_warning-dt)
	else: invert_time=maxf(0,invert_time-dt)
	if floor_warning>0: floor_warning=maxf(0,floor_warning-dt)
	elif floor_time>0:
		floor_time=maxf(0,floor_time-dt)
		if b.player.grounded: b.player.p.x+=70*sin(b.elapsed*1.1)*dt
	for key in erased.keys():
		erased[key]-=dt
		if erased[key]<=0: erased.erase(key)
	for i in range(forces.size()-1,-1,-1):
		var f=forces[i]
		f.age+=dt
		if f.warn>0: f.warn-=dt; continue
		f.life-=dt
		var direction=(f.p-b.player.p).normalized().rotated(f.rotation*f.age)
		b.player.p+=direction*f.strength*dt
		if f.life<=0: forces.remove_at(i)
	for i in range(mirrors.size()-1,-1,-1):
		mirrors[i].life-=dt
		# Rotating surfaces reflect travelling projectiles; laser layouts remain stationary.
		mirrors[i].angle+=mirrors[i].omega*dt
		if mirrors[i].life<=0: mirrors.remove_at(i)
	if b.index!=13 or b.transition>0 or b.tutorial!=null: return
	decision-=dt
	if decision>0: return
	decision=0.9 if b.state.difficulty<2 else 0.7 if b.state.difficulty<4 else 0.5
	for shot in b.shots:
		if shot.p.distance_to(b.boss_pos)<170 and shot.v.dot(b.boss_pos-shot.p)>0:
			var side=shot.v.normalized().orthogonal()*(70 if int(b.elapsed)%2==0 else -70)
			b.queue_world("dash",Vector2(clampf(b.boss_pos.x+side.x,200,1100),clampf(b.boss_pos.y+side.y,220,550)),0.3)
			break
