extends Node2D
const Data=preload("res://scripts/data.gd")
var boss_index=0
var locked=false
var animate=true
var time=0.0
func _process(dt: float) -> void:
	if animate:
		time+=dt
		queue_redraw()
func _draw() -> void:
	var d=Data.BOSSES[boss_index]
	var color=Color("61758c") if locked else Color(d.color)
	var sides=[3,24,4,4,12,6,5,6,24,24,8,7,9,4,12][boss_index]
	var vertices=PackedVector2Array()
	for i in sides: vertices.append(Vector2.from_angle(TAU*i/sides-PI/2+time*0.12)*55)
	draw_colored_polygon(vertices,Color(color,0.12))
	vertices.append(vertices[0])
	draw_polyline(vertices,color,3,true)
	draw_arc(Vector2.ZERO,76,0,TAU,96,Color(color,0.2),1,true)
	for i in 3:
		var point=Vector2.from_angle(TAU*i/3-time*0.2)*68
		draw_circle(point,4,color)
	if locked:
		draw_rect(Rect2(-20,-4,40,35),color,false,4)
		draw_arc(Vector2(0,-4),15,PI,TAU,24,color,4,true)
	else: draw_circle(Vector2.ZERO,10,color)
