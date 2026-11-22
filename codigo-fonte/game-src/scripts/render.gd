extends RefCounted
var training_forecast=preload("res://scripts/training_forecast.gd").new()
const Data = preload("res://scripts/data.gd")
var font: Font = ThemeDB.fallback_font
var projectile_renderer
var threat_indicators
var fitted_cache: Dictionary={}
var unit_polygons: Dictionary={}


func text(n: Node2D, pos: Vector2, value: String, size: int = 16, color: Color = Color("dce7f5")) -> void:
	if size<=24: size=roundi(size*float(n.state.settings.text_scale))
	n.draw_string(font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func fitted(value: String,size: int,width: float) -> String:
	var key=str(size)+":"+str(width)+":"+value
	if fitted_cache.has(key): return fitted_cache[key]
	var result=value
	if font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		if font.get_string_size("…",HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
			result=""
		else:
			var low=0
			var high=value.length()
			while low<high:
				var middle=(low+high+1)/2
				if font.get_string_size(value.left(middle)+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=width: low=middle
				else: high=middle-1
			result=value.left(low)+"…"
	if fitted_cache.size()>=256: fitted_cache.clear()
	fitted_cache[key]=result
	return result

func text_fit(n: Node2D,pos: Vector2,value: String,size: int,color: Color,width: float) -> void:
	var actual=roundi(size*float(n.state.settings.text_scale)) if size<=24 else size
	n.draw_string(font,pos,fitted(value,actual,width),HORIZONTAL_ALIGNMENT_LEFT,-1,actual,color)

static func hint(b,action: String) -> String:
	var pad=b.pad_active or b.input.profile_mode(b.state.settings)==3
	return b.input.label(action,"pad" if pad else "desktop")

func polygon(n: Node2D, p: Vector2, sides: int, radius: float, angle: float, color: Color, fill: bool = true, width: float = 2) -> void:
	if not unit_polygons.has(sides):
		var unit=PackedVector2Array()
		for i in sides: unit.append(Vector2.from_angle(TAU*i/sides))
		unit_polygons[sides]=unit
	var transform=Transform2D(angle,p).scaled_local(Vector2.ONE*radius)
	var points: PackedVector2Array=transform*unit_polygons[sides]
	if fill: n.draw_colored_polygon(points,Color(color,0.12))
	points.append(points[0])
	n.draw_polyline(points,color,width,true)

func glow(n: Node2D, p: Vector2, radius: float, color: Color, strength: float = 1.0) -> void:
	strength*=float(n.state.settings.get("neon",0.7))
	for i in range(3,0,-1):
		n.draw_circle(p,radius+i*8,Color(color,0.018*strength))

func bar(n: Node2D, p: Vector2, size: Vector2, ratio: float, color: Color) -> void:
	n.draw_rect(Rect2(p,size),Color("1c2b43"))
	n.draw_rect(Rect2(p,Vector2(size.x*clampf(ratio,0,1),size.y)),color)

func backdrop(n: Node2D, time: float, menu: bool = false) -> void:
	n.draw_rect(Rect2(0,0,1280,720),Color("080e1b"))
	var detail=float(n.state.settings.get("background",0.7))
	var bend=float(n.state.settings.get("post_fx",0.3))
	for i in (33 if detail>0.2 else 17):
		var x = i*(40.0 if detail>0.2 else 80.0)+sin(time*0.4+i*0.2)*bend*6
		n.draw_line(Vector2(x,0),Vector2(x,720),Color(0.11,0.19,0.29,0.3),1)
	for i in 19:
		var y = i*40.0
		n.draw_line(Vector2(0,y),Vector2(1280,y),Color(0.11,0.19,0.29,0.3),1)
	for i in int(40*detail):
		var x = fmod(i*157.3,1280)
		var y = fmod(i*91.7-time*(4+i%5),720)
		if y<0: y+=720
		n.draw_circle(Vector2(x,y),1.2,Color(0.32,0.93,0.88,0.13+0.1*sin(i+time)))
	if menu:
		var center = Vector2(950,343)
		for i in range(5,0,-1):
			n.draw_circle(center,100+i*38,Color(0.12,0.34,0.4,0.025))
		n.draw_arc(center,216,0,TAU,100,Color("23384c"),1,true)
		n.draw_arc(center,225,time*0.07,time*0.07+1.6,30,Color("52ede0"),2,true)
		n.draw_arc(center,225,time*0.07+PI,time*0.07+PI+1.6,30,Color("52ede0"),2,true)
		for i in 12:
			var a = i*TAU/12-time*0.05
			var p = center+Vector2.from_angle(a)*216
			n.draw_circle(p,3,Data.CYAN if i%3==0 else Color("304861"))
		polygon(n,center,3,140,-PI/2+sin(time*0.2)*0.12,Data.CYAN,true,2)
		polygon(n,center,3,114,PI/2-sin(time*0.2)*0.12,Color("497d8c"),true,1)
		polygon(n,center,4,34,time*0.2,Data.CYAN,true,3)
		n.draw_circle(center,8,Color("e2fffa"))
		text(n,Vector2(860,626),"THE GRID  /  NÚCLEO 001",13,Color("7a93a7"))

func opening(n: Node2D,time: float) -> void:
	n.draw_rect(Rect2(0,0,1280,720),Color("030610"))
	var progress=clampf(time/1.3,0,1)
	for x in range(0,1280,80): n.draw_line(Vector2(x,360),Vector2(x,360+360*progress),Color(Data.CYAN,0.12),1)
	for y in range(0,720,80): n.draw_line(Vector2(640,y),Vector2(640+640*progress,y),Color(Data.CYAN,0.12),1)
	var center=Vector2(950,350)
	var fracture=sin(clampf((time-0.8)/1.7,0,1)*PI)*110
	for i in 6:
		var point=center+Vector2.from_angle(i*TAU/6)*fracture
		polygon(n,point,3+i%4,30+progress*35,time*0.25+i,Color(Data.CYAN,progress*0.7),false,2)
	var fade=clampf((time-1.4)*1.5,0,1)
	text(n,Vector2(70,295),"PROJECT",66,Color(Color.WHITE,fade))
	text(n,Vector2(66,390),"CHAOS",100,Color(Data.CYAN,fade))
	text(n,Vector2(74,440),"DOMINE O IMPOSSÍVEL",23,Color(Data.CYAN,fade))

func battle(b) -> void:
	backdrop(b,b.elapsed)
	var color = Color(b.boss.color)
	var shake = Vector2(sin(b.elapsed*95),cos(b.elapsed*131))*b.shake*b.state.settings.shake+b.camera_offset
	b.draw_set_transform(shake+Vector2(640,380)*(1-b.view_zoom),0,Vector2.ONE*b.view_zoom)
	b.draw_rect(Rect2(b.arena_left,140,b.arena_right-b.arena_left,480),Color("101b2c"),false,2)
	for x in [b.arena_left,b.arena_right]:
		b.draw_line(Vector2(x,140),Vector2(x,620),Color(color,0.5),2)
	if b.mode == 0:
		var floor_y = 620 if b.gravity>0 else 140
		b.draw_line(Vector2(b.arena_left,floor_y),Vector2(b.arena_right,floor_y),Data.CYAN,3)
		for platform in b.platforms:
			b.draw_rect(platform,Color("1e4d5b"))
			b.draw_line(platform.position,Vector2(platform.end.x,platform.position.y),Data.CYAN,2)
			for i in 5:
				b.draw_line(platform.position+Vector2(i*30,14),platform.position+Vector2(i*30+7,21),Color("274152"),1)
	if b.shrink_time>0:
		b.draw_rect(Rect2(60,140,180,480),Color(Data.PINK,0.05 if b.shrink_delay>0 else 0.1))
		b.draw_rect(Rect2(1040,140,180,480),Color(Data.PINK,0.05 if b.shrink_delay>0 else 0.1))
	if b.force_time>0:
		for x in range(200,1100,150):
			text(b,Vector2(x,570),"→" if b.force_dir>0 else "←",38,Color(Data.PINK,0.3))
	# As previsões ficam atrás dos projéteis para preservar legibilidade.
	for h in b.hazards:
		var c = h.get("color",Data.PINK) if h.active else Data.GOLD
		if not h.get("harmful",true): c=Color(Data.CYAN,0.35)
		if h.kind == "laser":
			b.draw_line(h.p,h.end,Color(c,0.2),h.r+8,true)
			b.draw_line(h.p,h.end,c,h.r if h.active else 2,true)
			if h.get("glitch",false) and b.state.settings.post_fx>0:
				for j in 8:
					var at=h.p.lerp(h.end,j/8.0)
					b.draw_line(at,at+Vector2(12*sin(b.elapsed*8+j),8),Color(c,0.4),2,true)
			if not h.active:
				b.draw_circle(h.end,15,Color(c,0.15))
		elif h.kind == "zone":
			b.draw_circle(h.p,h.r,Color(c,0.2 if h.active else 0.06))
			b.draw_arc(h.p,h.r,0,TAU,64,c,3,true)
			text(b,h.p+Vector2(-10,6),"!",22,c)
			if h.has("grow"): b.draw_arc(h.p,175,0,TAU,64,Color(Data.GOLD,0.35),1,true)
		elif h.kind=="void":
			b.draw_rect(Rect2(60,140,1160,480),Color(Data.PINK,0.12 if h.active else 0.04))
			b.draw_circle(h.p,h.r,Color("102b31"))
			b.draw_arc(h.p,h.r,0,TAU,64,Data.CYAN,3,true)
			text(b,h.p+Vector2(-45,5),"ÁREA SEGURA",12,Data.CYAN)
		elif h.kind == "rect":
			b.draw_rect(h.rect,Color(c,0.2 if h.active else 0.06))
			b.draw_rect(h.rect,c,false,2)
			text(b,h.rect.get_center(),"!",20,c)
		elif h.kind == "rain" and not h.active:
			b.draw_line(h.p,Vector2(h.p.x,620),Color(c,0.2),2)
			polygon(b,h.p+Vector2(0,15),3,10,PI/2,c)
		elif h.kind == "wave" and not h.active:
			b.draw_line(Vector2(60,600),Vector2(1220,600),Color(c,0.15),2)
		else:
			polygon(b,h.p,int(h.get("shape",3 if h.kind=="rain" else 4)),h.r,PI/2,c)
	if b.field_time>0:
		b.draw_arc(b.field_center,150,0,TAU,48,Color(Data.PURPLE,0.35),2,true)
		for i in 6:
			var p=b.field_center+Vector2.from_angle(i*TAU/6+b.elapsed*0.2)*120
			b.draw_line(p,p+(b.field_center-p).normalized()*25,Data.PURPLE,2,true)
	for emitter in b.emitters:
		polygon(b,emitter.p,emitter.sides,24,-b.elapsed,Color(color,0.25 if emitter["false"] else 0.85),not emitter["false"],2)
		if not emitter["false"]: b.draw_circle(emitter.p,4,Color.WHITE)
		if emitter.get("role","")=="portal":
			for ring in 2:
				b.draw_arc(emitter.p,30+ring*8,b.elapsed*(1 if ring==0 else -1),b.elapsed*(1 if ring==0 else -1)+PI*1.5,24,Data.CYAN,2,true)
	for e in b.world_events:
		if e.kind in ["teleport","dash"]:
			polygon(b,e.value,4,40,b.elapsed,Data.GOLD,false,2)
			if e.kind=="dash": b.draw_line(b.boss_pos,e.value,Color(Data.GOLD,0.4),2)
		if e.kind=="gravity":
			for x in [180,640,1100]:
				text(b,Vector2(x,195 if e.value.y<0 else 590),"↑" if e.value.y<0 else "↓",28,Data.GOLD)
	if b.world_transition_fx>0:
		var progress=1-b.world_transition_fx/0.7
		var strength=float(b.state.settings.transition_intensity)*float(b.state.settings.decorations)
		var opacity=(1-progress)*strength*(0.35 if b.state.settings.reduced_flash else 0.6)
		if b.world_transition_kind=="gravity":
			for x in range(180,1200,170):
				var points=PackedVector2Array()
				for y in range(160,610,30): points.append(Vector2(x+sin(y*0.025+progress*PI)*14*strength,y))
				b.draw_polyline(points,Color(Data.PURPLE,opacity),1,true)
		else:
			for i in 3: polygon(b,Vector2(640,380),4,80+(progress+i*0.2)*250,PI/4,Color(Data.CYAN,opacity),false,2)
	for mirror in b.mechanics.mirrors:
		var tangent=Vector2.from_angle(mirror.angle)*mirror.length/2
		b.draw_line(mirror.center-tangent,mirror.center+tangent,Data.CYAN,5,true)
		b.draw_line(mirror.center-tangent*0.9,mirror.center+tangent*0.9,Color.WHITE,1,true)
	for form in b.mechanics.forms:
		if form.hp<=0: continue
		polygon(b,form.p,int(b.boss.sides),form.radius,b.elapsed*0.2,color,true,3)
		polygon(b,form.p,4,8,-b.elapsed,Color.WHITE,true,2)
		bar(b,form.p+Vector2(-35,form.radius+10),Vector2(70,4),form.hp/maxf(1,form.max_hp),color)
	for force in b.mechanics.forces:
		var c=Data.GOLD if force.warn>0 else Data.PURPLE
		b.draw_arc(force.p,100,0,TAU,40,Color(c,0.5),2,true)
		for i in 6:
			var direction=Vector2.from_angle(i*TAU/6+force.age*force.rotation)
			var p=force.p+direction*85
			var end=p+direction*(20 if force.strength<0 else -20)
			b.draw_line(p,end,c,2,true)
			polygon(b,end,3,5,(end-p).angle(),c)
	if b.mechanics.invert_time>0:
		text(b,Vector2(435,250),"← EIXO X INVERTE →" if b.mechanics.invert_warning>0 else "← EIXO X INVERTIDO →",18,Data.GOLD)
	if b.mechanics.floor_time>0:
		for x in range(150,1150,120): text(b,Vector2(x,600),"↔",24,Data.GOLD)
	if b.mechanics.scenery_spin!=0:
		polygon(b,Vector2(640,380),4,210,b.elapsed*b.mechanics.scenery_spin,Color(color,0.25),false,2)
	if b.mechanics.charge>0:
		b.draw_arc(b.boss_pos,80,-PI/2,-PI/2+TAU*clampf(1-b.mechanics.charge/1.8,0,1),48,Data.GOLD,4,true)
	if b.mechanics.parry_window>0: b.draw_arc(b.boss_pos,70,0,TAU,48,Data.GOLD,5,true)
	var boss_size = 58.0 + (b.phase-1)*5
	if (b.index==0 and b.phase==3) or (b.index==9 and b.phase==3): boss_size=88
	if b.index in [11,12] and b.phase>=5: boss_size=95
	if b.intro>0:
		var entrance=clampf(1-b.intro/2.3,0,1)
		boss_size*=lerpf(0.3,1.0,smoothstep(0,1,entrance))
		var opacity=float(b.state.settings.decorations)*sin(entrance*PI)
		for i in 3: polygon(b,b.boss_pos,3+i,40+(1-entrance)*(90+i*35),entrance*PI+i,Color(color,opacity),false,2)
	if b.mechanics.forms.is_empty():
		if b.state.settings.quality>0: glow(b,b.boss_pos,boss_size,color,2)
		var boss_color = Color.WHITE if b.boss_flash>0 and not b.state.settings.reduced_flash else color
		if b.index == 1 or b.index == 4 or b.index == 8 or b.index == 9:
			b.draw_arc(b.boss_pos,boss_size+17,b.elapsed*0.4,b.elapsed*0.4+TAU*0.83,64,color,2,true)
			b.draw_arc(b.boss_pos,boss_size+25,-b.elapsed*0.3,-b.elapsed*0.3+TAU*0.6,64,Color(color,0.5),1,true)
		polygon(b,b.boss_pos,int(b.boss.sides),boss_size,b.elapsed*0.2-PI/2,boss_color,true,3)
		polygon(b,b.boss_pos,int(b.boss.sides),boss_size*0.66,-b.elapsed*0.3+PI/2,Color(color,0.6),false,1)
		polygon(b,b.boss_pos,4,14,b.elapsed*0.5,Color("e9f4ff"),true,2)
		boss_signature(b,color,boss_size)
		if b.index==14:
			b.draw_arc(b.boss_pos,35,0,TAU,40,Data.GOLD,2,true)
			b.draw_circle(b.boss_pos+(b.player.p-b.boss_pos).normalized()*15,9,Color("ffffff"))
	if b.stage=="stunned": text(b,b.boss_pos+Vector2(-53,-85),"ATORDOADO",13,Data.GOLD)
	if b.index==9 and b.phase<3:
		for i in 2:
			var p=b.core_position(i)
			if p.distance_to(b.boss_pos)>5 and b.eclipse_hp[i]>0: polygon(b,p,40,boss_size,b.elapsed,Data.PURPLE,true,3)
			bar(b,p+Vector2(-60,78),Vector2(120,5),b.eclipse_hp[i]/(b.boss_max/2),Data.GOLD if i==0 else Data.PURPLE)
			text(b,p+Vector2(-22,103),"SOL" if i==0 else "UMBRA",11)
	if b.index == 6:
		for i in 2:
			var p = b.boss_pos+Vector2.from_angle(b.elapsed+i*PI)*110
			polygon(b,p,int(b.boss.sides),25,-b.elapsed,color,true,2)
	for s in b.shots:
		preload("res://scripts/weapon_presentation.gd").draw(b,s)
	if b.player.beam_time>0:
		var end=b.player.p+b.player.aim*b.player.beam_length
		b.draw_line(b.player.p,end,Color(Data.CYAN,0.13),18,true)
		b.draw_line(b.player.p,end,Data.CYAN,3,true)
	if projectile_renderer==null: projectile_renderer=preload("res://scripts/projectile_renderer.gd").new()
	projectile_renderer.draw(b)
	for s in b.bullets:
		if not b.hitboxes and s.kind in ["circle","triangle","square"] and s.age>=s.delay and not s.has("replay") and not s.has("rewind"): continue
		if not s.parry:
			if s.kind in ["recursive","explosive"]:
				for branch in 3: b.draw_circle(s.p+Vector2.from_angle(branch*TAU/3)*3.5,1.5,Color.WHITE)
			elif s.kind=="seek":
				b.draw_arc(s.p,s.r+4,0,TAU*clampf(1-s.age/maxf(0.001,float(s.get("seek_duration",1.1))),0.01,1),16,Color.WHITE,1,true)
				b.draw_line(s.p,s.p+s.v.normalized()*(s.r+7),Color.WHITE,1,true)
			elif s.kind=="bounce": polygon(b,s.p,4,s.r+3,PI/4,projectile_renderer.color_for(s,b),false,1)
		if s.kind == "frozen" and s.age>0.35 and s.age<1.25:
			b.draw_arc(s.p,s.r+6,0,TAU,16,Data.GOLD,1,true)
		if s.age<s.delay:
			b.draw_arc(s.p,s.r+9,0,TAU,20,Data.GOLD,2,true)
			b.draw_line(s.p,s.p+s.v.normalized()*40,Color(Data.GOLD,0.5),1,true)
		if s.kind=="zigzag" and s.age<0.9:
			b.draw_line(s.p,s.p+s.v.normalized().rotated(0.55)*50,Color(Data.GOLD,0.6),1,true)
		if s.has("replay") and s.replay_warning>0 and s.replay.size()>1: b.draw_polyline(PackedVector2Array(s.replay),Color(Data.GOLD,0.35),1,true)
		if b.hitboxes: b.draw_arc(s.p,s.r,0,TAU,12,Color.WHITE,1)

		if s.has("rewind") and s.rewind_warning>0 and s.rewind.size()>1: b.draw_polyline(PackedVector2Array(s.rewind),Color(Data.GOLD,0.35),1,true)
	if b.custom.get("trajectories",false):
		training_forecast.refresh(b)
		for points in training_forecast.tracks: b.draw_polyline(points,Color(Data.GOLD,0.3),1)
		text(b,Vector2(80,173),"PREVISÃO · 1 s · perseguidor usa posição atual"+(" · amostra dos tiros próximos" if training_forecast.limited else ""),12,Data.GOLD)
	var pl = b.player
	if pl.rupture_fx>0:
		var progress=1-pl.rupture_fx/0.65
		var strength=float(b.state.settings.explosion_fx)*float(b.state.settings.effect_opacity)
		if b.state.settings.reduced_flash: strength*=0.4
		# Expansion eases visually; physics and enemy speed remain unchanged.
		for i in 3:
			polygon(b,pl.p,6+i*2,18+pow(progress,0.55)*(100+i*45),progress*0.4,Color(Data.PURPLE,(1-progress)*strength),false,2)
	var player_color=Color(preload("res://scripts/expansion_ui.gd").COLORS[clampi(int(b.state.profile().get("skin",0)),0,8)])
	if b.state.settings.quality>0:
		for i in range(pl.trail.size()-1,0,-1):
			if i%2==0 and i<2+12*b.state.settings.trails: b.draw_rect(Rect2(pl.trail[i]-Vector2.ONE*10,Vector2.ONE*20),Color(player_color,(1-float(i)/14)*0.16))
	if b.slow_time>0 and b.slow_radius>0: b.draw_arc(b.slow_center,b.slow_radius,0,TAU,96,Color(Data.CYAN,0.5),2,true)
	var visible_player = b.state.settings.reduced_flash or pl.invulnerable<=0 or pl.dash_time>0 or int(b.elapsed*14)%2==0
	if visible_player:
		if b.state.settings.quality>0: glow(b,pl.p,15,player_color)
		polygon(b,pl.p,4,17,PI/4+pl.v.x*0.0003,player_color,true,2.5)
		b.draw_rect(Rect2(pl.p-Vector2.ONE*5,Vector2.ONE*10),Color("e3fffa"))
	if pl.invulnerable>0 and pl.dash_time<=0: polygon(b,pl.p,6,24,b.elapsed*0.4,Color(player_color,0.6),false,1.5)
	if pl.parry_time>0: b.draw_arc(pl.p,36,0,TAU,40,Data.GOLD,4,true)
	if pl.parry_miss_time>0 and b.state.settings.parry_info:
		for i in 4: b.draw_arc(pl.p,30,PI/4+i*PI/2,PI/4+i*PI/2+0.4,8,Color(Data.PINK,pl.parry_miss_time/0.35),2,true)
	if pl.air_jump_time>0:
		for i in 2: b.draw_arc(pl.p+Vector2(0,18*b.gravity),14+i*9+(0.3-pl.air_jump_time)*25,0,TAU,24,Color(player_color,pl.air_jump_time/0.3),2,true)
	if pl.charge>0:
		b.draw_arc(pl.p,26,-PI/2,-PI/2+pl.charge*TAU,32,player_color,3,true)
		b.draw_circle(pl.p,5+pl.charge*5,Color("e3fffa"))
	if b.hitboxes:
		b.draw_circle(pl.p,7,Color(1,1,1,0.6))
		b.draw_arc(b.boss_pos,52,0,TAU,32,Color.WHITE,1)
	var aim_point = pl.p+pl.aim*52
	var cross=5*b.state.settings.crosshair
	var aim_color=[player_color,Color.WHITE,Data.GOLD,Data.PINK][clampi(int(b.state.settings.crosshair_color),0,3)]
	if b.state.settings.show_crosshair: b.draw_line(aim_point-pl.aim.orthogonal()*cross,aim_point+pl.aim.orthogonal()*cross,aim_color,1)
	if b.state.settings.show_crosshair: b.draw_line(aim_point-pl.aim*cross,aim_point+pl.aim*cross,aim_color,1)
	for fx in b.particles: b.draw_rect(Rect2(fx.p,Vector2.ONE*3),Color(fx.color,minf(1,fx.life*2)*b.state.settings.effect_opacity))
	for number in b.damage_numbers: text(b,number.p,str(roundi(number.amount)),16,Color(Data.CYAN,number.life/0.8))
	for r in b.ripples: b.draw_arc(r.p,r.r*r.age/0.7,0,TAU,64,Color(r.color,1-r.age/0.7),2,true)
	b.draw_set_transform(Vector2.ZERO)
	if not b.external_hud: hud(b,b)

func hud(b,n: Node2D) -> void:
	var pl=b.player
	var color=Color(b.boss.color)
	# HUD em regiões fora da área de colisão.
	n.draw_rect(Rect2(0,0,1280,120),Color("0c1423"))
	text(n,Vector2(60,35),"NEX",20,Data.CYAN)
	text(n,Vector2(117,34),"%03d / %03d" % [pl.hp,pl.max_hp],13)
	if b.state.settings.health_bars: bar(n,Vector2(60,47),Vector2(235,8),(maxf(0,n.health) if b.external_hud and n!=b else pl.hp)/pl.max_hp,Data.CYAN)
	bar(n,Vector2(60,66),Vector2(112,4),pl.energy/100,Color("5a9ee8"))
	bar(n,Vector2(182,66),Vector2(113,4),pl.rupture/100,Data.PURPLE)
	text(n,Vector2(60,88),"ENERGIA %d" % pl.energy,10,Color("6f9dc0"))
	text(n,Vector2(182,88),"RUPTURA %d" % pl.rupture,10,Data.PURPLE)
	for i in pl.max_charges: polygon(n,Vector2(316+i*18,50),4,5,PI/4,Data.CYAN if i<pl.charges else Color("263b4d"))
	text(n,Vector2(430,33),b.boss.name,23,color)
	text(n,Vector2(740,31),"FASE %02d / %02d" % [b.phase,b.phase_count],12,Color("8298b1"))
	if b.state.settings.health_bars: bar(n,Vector2(430,47),Vector2(420,8),(maxf(0,n.boss_health) if b.external_hud and n!=b else b.boss_hp)/b.boss_max,color)
	for i in range(1,b.phase_count):
		n.draw_line(Vector2(430+420.0*i/b.phase_count,45),Vector2(430+420.0*i/b.phase_count,57),Color("0c1423"),3)
	text(n,Vector2(430,79),b.boss.title,11,Color("8298b1"))
	text(n,Vector2(1050,34),"%02d:%02d" % [int(b.elapsed)/60,int(b.elapsed)%60],22)
	if b.state.settings.show_combo: text(n,Vector2(1050,61),"COMBO  ×%03d" % b.combo,13,Data.CYAN)
	text(n,Vector2(1050,105),"%d PONTOS" % preload("res://scripts/scoring.gd").points(b),11,Data.GOLD)
	text(n,Vector2(1050,85),Data.DIFFICULTIES[b.state.difficulty].name.to_upper(),11,Color("8298b1"))
	text(n,Vector2(60,113),("PLATAFORMA  /  GRAVIDADE " + ("↓" if b.gravity>0 else "↑")) if b.mode==0 else "ARENA LIVRE  /  MOVIMENTO 360°",11,Data.CYAN)
	var context=""
	if b.custom.has("rush_context"):
		var rush=b.custom.rush_context
		context="RUSH %d/%d · FALTAM %d · %.1fs · %d pts" % [rush.index,rush.count,rush.count-rush.index,rush.time+b.elapsed,rush.score]
	if b.training: context+=(" · " if not context.is_empty() else "")+"TREINO · INVULNERÁVEL · SEM RECOMPENSAS"
	elif b.custom.get("practice",false): context+=(" · " if not context.is_empty() else "")+"TREINO · DANO ATIVO · SEM RECOMPENSAS"
	if not context.is_empty(): text_fit(n,Vector2(430,113),context,11,Data.GOLD,600)
	n.draw_rect(Rect2(0,641,1280,79),Color("0c1423"))
	text(n,Vector2(60,668),Data.WEAPONS[int(b.state.profile().weapon)].name.to_upper(),13,Data.CYAN)
	if not b.state.settings.simple_hud: text_fit(n,Vector2(60,694),"DASH  ["+hint(b,"dash")+"]     PARRY  ["+hint(b,"parry")+"]",11,Color("8298b1"),400)
	text_fit(n,Vector2(480,668),b.attack_label,13,Data.GOLD if b.stage=="warning" else Color("a0b3c9"),555)
	if not b.state.settings.simple_hud: text_fit(n,Vector2(480,694),Data.SPECIALS[b.state.profile().special]+(" · %.1fs" % pl.special_reload if pl.special_reload>0 else " · PRONTO")+"  /  RUPTURA ["+hint(b,"rupture")+"]",11,Color("8298b1"),555)
	text_fit(n,Vector2(1060,679),"PAUSA ["+hint(b,"pause")+"]",12,Color("8298b1"),160)
	if b.message_time>0 and (not b.message.begins_with("PARRY") or b.state.settings.parry_info) and (not b.message.begins_with("PERFECT") or b.state.settings.dodge_info): text(n,b.world_to_screen(pl.p)+Vector2(-55,-40),b.message,16,Data.GOLD if b.message.begins_with("PARRY") else Data.CYAN)
	if b.tutorial!=null and not b.tutorial.done:
		polygon(n,b.world_to_screen(b.tutorial.marker),4,29,b.elapsed,Data.GOLD,false,2)
		n.draw_rect(Rect2(290,154,740,100),Color(0.02,0.04,0.08,0.94))
		text(n,Vector2(315,181),"%02d / 11 · %s" % [b.tutorial.step+1,b.tutorial.TITLES[b.tutorial.step]],18,Data.CYAN)
		text_fit(n,Vector2(315,212),b.tutorial.HELP[b.tutorial.step],17,Color("dce7f5"),690)
		text_fit(n,Vector2(315,239),b.tutorial.controls_hint(b),12,Data.GOLD,690)
	if b.mechanics.countdown>0:
		text(n,Vector2(610,260),str(ceili(b.mechanics.countdown)),48,Data.GOLD)
	if b.state.settings.contextual_hints and b.elapsed<6 and b.intro<=0 and b.tutorial==null:
		var message="DASH: "+hint(b,"dash")+" · PARRY: "+hint(b,"parry")+" · SIGA OS AVISOS DOURADOS"
		text_fit(n,Vector2(340,135),message,12,Data.GOLD,850)
	if b.state.settings.offscreen_warnings:
		if threat_indicators==null: threat_indicators=preload("res://scripts/threat_indicators.gd").new()
		threat_indicators.draw(b,n)
	if b.input.down("info") and b.intro<=0 and b.transition<=0:
		n.draw_rect(Rect2(330,245,620,190),Color(0.02,0.04,0.08,0.95))
		text(n,Vector2(355,277),"INFORMAÇÕES · SOLTE ["+b.input.label("info")+"] PARA FECHAR",16,Data.CYAN)
		text(n,Vector2(355,310),"Arma: "+Data.WEAPONS[b.state.profile().weapon].name,16)
		text(n,Vector2(355,339),"Especial: "+Data.SPECIALS[b.state.profile().special]+" · recarga %.1fs" % pl.special_reload,16)
		text(n,Vector2(355,368),"Dash %.1fs · Parry %.1fs · Ruptura %d%%" % [maxf(0,(0.95 if "dash" in b.state.profile().upgrades else 1.2)-pl.dash_reload) if pl.charges<pl.max_charges else 0,pl.parry_reload,pl.rupture],16)
		text(n,Vector2(355,400),"Perigos têm avisos. O símbolo + identifica tiros rebatíveis.",15,Data.GOLD)
	if b.intro>0 or b.transition>0:
		var progress=clampf(1-b.transition/1.8,0,1) if b.transition>0 else clampf(1-b.intro/2.3,0,1)
		var center=Vector2(640,345)
		var distance=250*(1-progress)
		if b.index==9 and b.phase==3 and b.transition>0:
			for i in 2:
				var core_color=Data.GOLD if i==0 else Data.PURPLE
				polygon(n,center+Vector2((-1 if i==0 else 1)*distance,0),40,55+progress*25,b.elapsed,core_color,true,3)
			polygon(n,center,12,30+progress*65,b.elapsed,Color(color,progress),false,3)
		for i in 2:
			var sign_x=-1 if i==0 else 1
			polygon(n,center+Vector2(sign_x*distance,0),int(b.boss.sides),70+30*progress,progress*PI*(b.index%3+1)*sign_x,Color(color,0.35),false,2)
		n.draw_rect(Rect2(0,255,1280,180),Color(0.02,0.04,0.08,0.35 if b.index==9 and b.phase==3 else 0.92))
		var headline = b.boss.name if b.intro>0 else Data.PHASE_NAMES[b.index][b.phase-1]
		var sub = b.boss.quote if b.intro>0 else "FASE %02d  /  %s" % [b.phase,"ARENA LIVRE" if b.mode_for_phase(b.phase)==1 else "PLATAFORMA"]
		text(n,Vector2(640-font.get_string_size(headline,HORIZONTAL_ALIGNMENT_LEFT,-1,42).x/2,335),headline,42,color)
		text(n,Vector2(640-font.get_string_size(sub,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x/2,377),sub,17)

func boss_signature(b,c: Color,r: float) -> void:
	var p=b.boss_pos
	var t=b.elapsed
	var pressure=1.0+0.12*sin(t*8) if b.stage=="attack" else 1.0
	match b.index:
		0:
			for i in 3:
				var tip=p+Vector2.from_angle(i*TAU/3-PI/2+t*0.2)*r*pressure
				b.draw_line(p,tip,Color(c,0.6),2,true)
		1:
			for i in 4:
				var satellite=p+Vector2.from_angle(t+i*PI/2)*r*1.7
				polygon(b,satellite,8,9,t,c)
		2:
			var corners=PackedVector2Array()
			for offset in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]: corners.append(p+offset*r*0.55)
			var depth=Vector2(20*sin(t),-22)
			for i in 4:
				b.draw_line(corners[i],corners[i]+depth,c,2,true)
				b.draw_line(corners[i]+depth,corners[(i+1)%4]+depth,c,2,true)
		3:
			for i in 5: b.draw_arc(p,r+8+i*4,-t+i*0.3,-t+i*0.3+0.7,20,Color.from_hsv(i*0.17,0.5,1),2,true)
		4:
			for i in 12:
				var direction=Vector2.from_angle(i*TAU/12)
				b.draw_line(p+direction*r*0.8,p+direction*r,c,2,true)
			b.draw_line(p,p+Vector2.from_angle(-PI/2+t)*r*0.7,c,3,true)
			b.draw_line(p,p+Vector2.from_angle(-PI/2+t/12)*r*0.45,Color.WHITE,2,true)
		5:
			for i in 3: polygon(b,p+Vector2(-90-i*22,0),3,12,PI+sin(t)*0.2,c,false,2)
		6:
			for i in 5:
				var x=sin(t*4+i*17)*r
				b.draw_line(p+Vector2(x,-r+i*25),p+Vector2(x+35,-r+i*25),Color(c,0.5),3)
		7:
			for i in 6:
				var point=p+Vector2.from_angle(i*TAU/6+t*0.2)*r*0.65
				polygon(b,point,6,17,-t,c,false,1)
		8:
			b.draw_circle(p,r*0.5,Color("050713"))
			b.draw_arc(p,r*0.56,t,t+PI*1.7,42,Color(c,0.7),2,true)
		9:
			if b.phase>=3:
				for i in 2: b.draw_arc(p,r*(1.2+i*0.2),t+i*PI,t+i*PI+PI*0.8,30,Data.GOLD if i==0 else Data.PURPLE,3,true)
		10:
			for i in 7: polygon(b,p+Vector2.from_angle(i*TAU/7+t)*r*1.3,3,8+sin(t+i)*3,-t,c,false,1)
		11,12:
			for i in b.phase+1: polygon(b,p,3+i, r*(0.65+i*0.12),t*(0.1 if i%2==0 else -0.1),Color(c,0.25),false,1)
		13:
			b.draw_line(p,p+(b.player.p-p).normalized()*r*1.2,Data.PURPLE,3,true)
		14:
			var points=PackedVector2Array()
			for i in 33:
				var angle=i*TAU/32
				points.append(p+Vector2(cos(angle)*r*1.5,sin(angle)*r*0.55))
			b.draw_polyline(points,c,3,true)
