extends Node2D
signal finished
var state
var chapter=0
var time=0.0
var renderer=preload("res://scripts/render.gd").new()
const TEXT=[
	["Doze Arquitetos sustentavam as leis da Grid.","CHAOS rompeu a ordem. NEX despertou entre os fragmentos.","Recupere Forma, Movimento e Espaço. Encontre seu próprio caminho."],
	["A fundação resiste, mas a realidade perdeu seus limites.","Luz, Tempo e Direção já não obedecem às mesmas regras.","NEX: Se as leis mudaram, eu também posso aprender."],
	["Informação se repete até esquecer sua origem.","GLITCH corrompe. FRACTAL multiplica. NULL apaga.","NEX: A consciência permanece mesmo quando o mapa desaparece."],
	["Luz e sombra guardam o último caminho até a Criação.","ENTROPY desfaz a ordem. CHAOS espera no centro da Grid.","NEX: Não vim apagar a mudança. Vim devolver a escolha."]]

func _process(dt: float) -> void:
	time+=dt
	queue_redraw()
	if time>=8:
		set_process(false)
		finished.emit()

func _draw() -> void:
	draw_rect(Rect2(0,0,1280,720),Color("080e1b"))
	var colors=[Color("52ede0"),Color("b184fa"),Color("93f494"),Color("cc5af2")]
	var c=colors[chapter]
	var motion=time*float(state.settings.transition_intensity)
	for i in 12:
		var angle=i*TAU/12+motion*0.06
		var radius=145+sin(motion*0.7+i)*18
		var p=Vector2(990,345)+Vector2.from_angle(angle)*radius
		renderer.polygon(self,p,3+i%6,14,motion*0.1,Color(c,0.25 if i/3!=chapter else 0.9),true,2)
		draw_line(p,Vector2(990,345),Color(c,0.15),1)
	renderer.polygon(self,Vector2(990,345),4,26,motion*0.15,c,true,3)
	if state.settings.subtitles:
		for i in 3:
			var fade=clampf((time-i*1.5)*1.5,0,1) if state.settings.transition_intensity>0 else 1.0
			var size=roundi(18*state.settings.text_scale)
			var lines=preload("res://scripts/narrative_layout.gd").lines(TEXT[chapter][i],ThemeDB.fallback_font,size,735)
			for row in lines.size():
				draw_string(ThemeDB.fallback_font,Vector2(65,265+i*90+row*(size+6)),lines[row],HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(Color("dfebf7"),fade))
