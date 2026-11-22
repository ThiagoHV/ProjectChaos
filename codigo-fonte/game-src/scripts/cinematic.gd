extends Node2D
signal finished
var state
var audio
var kind="normal"
var time=0.0
var scene=-1
var renderer=preload("res://scripts/render.gd").new()
const CHOICES={
	"RECONSTRUIR A ORDEM":["As linhas se reconectam, sem apagar suas diferenças.","NEX reconstrói a Grid. Suas leis agora podem evoluir."],
	"LIBERTAR OS NÚCLEOS":["Os núcleos deixam o centro e escolhem novas órbitas.","A Grid se abre. Cada consciência encontra seu caminho."],
	"UNIR ORDEM E POSSIBILIDADE":["Uma rede viva une os núcleos sem aprisioná-los.","Ordem e mudança passam a sustentar a mesma dimensão."]}
const CAPTIONS={"normal":["As regras se quebraram. Os núcleos permaneceram.","NEX reúne aquilo que os Arquitetos separaram.","A Grid respira. Algumas regiões ainda estão fragmentadas.","Doze núcleos restaurados. A reconstrução apenas começou."],"true":["Além do caos, existe o primeiro esboço da criação.","Os Arquitetos criaram NEX para aprender além de suas leis.","Nenhuma lei precisa ser uma prisão.","Uma nova realidade nasce da sua escolha."],"secret":["O primeiro NEX deixou um eco entre as dimensões.","O Observador guardou cada escolha, cada tentativa.","Doze fragmentos. Uma consciência.","NEX não veio de fora. NEX sempre foi parte da Grid."]}

func _process(dt: float) -> void:
	time+=dt
	var next=mini(3,int(time/5))
	if next!=scene:
		scene=next
		audio.cue("voice")
	queue_redraw()
	if time>=20:
		set_process(false)
		finished.emit()

func _draw() -> void:
	var cyan=Color("52ede0")
	var accent=Color("f0a5ff") if kind=="true" else Color("f4ca66") if kind=="secret" else cyan
	draw_rect(Rect2(0,0,1280,720),Color("050b15"))
	var motion=time*float(state.settings.transition_intensity)
	var progress=clampf(fmod(time,5)/5,0,1) if state.settings.transition_intensity>0 else 1.0
	var center=Vector2(640,355)
	for i in 12:
		var angle=i*TAU/12+motion*0.08
		var radius=lerpf(300,120,progress) if scene==1 else lerpf(80,260,progress) if scene==0 else 190.0
		var point=center+Vector2.from_angle(angle)*radius
		var color=Color(preload("res://scripts/data.gd").BOSSES[i].color)
		renderer.polygon(self,point,3+i%6,12+8*sin(progress*PI),motion*0.2,color,true,2)
		if scene>=1: draw_line(point,center,Color(color,0.1+progress*0.2),1,true)
	if scene>=2:
		var choice=state.profile().get("ending_choice","") if kind=="true" else ""
		if choice=="LIBERTAR OS NÚCLEOS":
			for i in 12:
				var angle=i*TAU/12+motion*0.06
				var point=center+Vector2.from_angle(angle)*(200+progress*180)
				draw_circle(point,5,accent)
				draw_arc(point,20+progress*20,0,TAU,30,Color(accent,0.4),1,true)
		elif choice=="UNIR ORDEM E POSSIBILIDADE":
			for i in 12:
				var a=center+Vector2.from_angle(i*TAU/12+motion*0.08)*190
				var z=center+Vector2.from_angle((i+5)*TAU/12+motion*0.08)*190
				draw_line(a,z,Color(accent,0.25),1,true)
		for i in 22:
			var x=i*60.0
			var opacity=progress*0.24 if choice=="RECONSTRUIR A ORDEM" else progress*0.12
			if choice=="LIBERTAR OS NÚCLEOS": opacity=(1-progress)*0.08
			draw_line(Vector2(x,180),Vector2(x,560),Color(cyan,opacity),1)
			if i<8: draw_line(Vector2(0,180+i*50),Vector2(1280,180+i*50),Color(cyan,opacity),1)
	if kind=="normal" and scene>=2:
		# The normal ending deliberately leaves fragmented regions of the Grid.
		for i in 7:
			var point=Vector2(150+i*155,440+sin(i*2.0)*70)
			renderer.polygon(self,point,3,18,0.4,Color(accent,0.3),false,1)
			draw_line(point,point+Vector2(25,-15),Color(accent,0.35),2)
	elif kind=="secret":
		# A visible chain links NEX PRIME's first cycle to the Observer's memory.
		for i in 5:
			var point=Vector2(260+i*190,350+sin(i*PI/2+motion*0.3)*60)
			renderer.polygon(self,point,4,18+i*3,PI/4,Color(accent,0.25+i*0.1),false,2)
			if i>0: draw_line(Vector2(260+(i-1)*190,350+sin((i-1)*PI/2+motion*0.3)*60),point,Color(accent,0.3),1)
		if scene>=2:
			draw_arc(center,120,0.2,PI-0.2,40,accent,2,true)
			draw_arc(center,120,PI+0.2,TAU-0.2,40,accent,2,true)
	var sides=4 if kind!="true" else 4+maxi(0,scene)*2
	renderer.polygon(self,center,sides,38+sin(motion)*5,motion*0.15,accent,true,3)
	draw_circle(center,7,Color.WHITE)
	if scene==3:
		for i in 4: draw_arc(center,95+i*25,0,TAU,80,Color(accent,0.3-i*0.05),2,true)
	if state.settings.subtitles and scene>=0:
		var caption=caption_at(scene)
		var font=ThemeDB.fallback_font
		var size=int(22*state.settings.text_scale)
		var lines=preload("res://scripts/narrative_layout.gd").lines(caption,font,size,1120)
		for index in lines.size():
			var line=lines[index]
			var y=600+(index-(lines.size()-1)*0.5)*(size+7)
			draw_string(font,Vector2((1280-font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)/2,y),line,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("e4f4ff"))

func caption_at(index: int) -> String:
	var choice=state.profile().get("ending_choice","")
	if kind=="true" and index>=2 and CHOICES.has(choice): return CHOICES[choice][index-2]
	return CAPTIONS[kind][index]
